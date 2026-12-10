pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The pass password store: its entries, and copying an entry's password or
// username to the clipboard. Listing reads only file names, so nothing is
// decrypted until something is copied (GPG then asks for the passphrase,
// see modules/auth/Pinentry.qml).
//
// Copies go straight from pass to wl-copy, marked sensitive so the
// clipboard history (cliphist) skips them, and never pass through the
// shell's memory or a command line. They're cleared after
// Settings.pass.clearSeconds unless something else was copied since.
Singleton {
    id: root

    readonly property string storeDir:
        Quickshell.env("PASSWORD_STORE_DIR") || Quickshell.env("HOME") + "/.password-store"

    // Entry names ("github/personal"), A–Z.
    property var entries: []
    property bool loaded: false
    // False when there's no store (or pass isn't set up).
    property bool available: false

    // A copy waiting to be cleared: { name, field } or null.
    property var onClipboard: null
    // gpg-agent remembers a passphrase, so copies don't ask for it
    // (until it expires, or lock()).
    property bool unlocked: false
    readonly property int clearSeconds: Settings.pass.clearSeconds

    // After a copy: field is "password" or "username". On failure, reason
    // is the field (decrypting failed or was cancelled) or "no username".
    signal copied(string name, string field)
    signal failed(string name, string reason)

    function refresh() {
        list.running = true
        checkLock()
    }
    Component.onCompleted: refresh()

    // Lock ---------------------------------------------------------------

    // Make gpg-agent forget every passphrase it remembers, so the next
    // copy (or any other use of the keys) asks again.
    function lock() {
        locker.running = true
    }
    Process {
        id: locker
        command: ["gpg-connect-agent", "--no-autostart", "reloadagent", "/bye"]
        onExited: root.checkLock()
    }

    // gpg-agent lists each key as "S KEYINFO <keygrip> D - - <cached> ...":
    // "1" when its passphrase is remembered. Without an agent running,
    // nothing is.
    function checkLock() { if (!lockQuery.running) lockQuery.running = true }
    Process {
        id: lockQuery
        command: ["gpg-connect-agent", "--no-autostart", "keyinfo --list", "/bye"]
        stdout: StdioCollector {
            onStreamFinished: root.unlocked = this.text.split("\n")
                .some(line => line.startsWith("S KEYINFO ") && line.split(" ")[6] === "1")
        }
        onExited: code => { if (code !== 0) root.unlocked = false }
    }
    // Passphrases expire on gpg-agent's own clock: check now and then.
    Timer {
        interval: 15000
        repeat: true
        running: root.available
        onTriggered: root.checkLock()
    }

    Process {
        id: list
        command: ["sh", "-c", 'cd "$1" 2>/dev/null && find . -name "*.gpg" -not -path "./.git/*" -type f', "sh", root.storeDir]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = this.text.split("\n").filter(l => l !== "")
                    .map(l => l.replace(/^\.\//, "").replace(/\.gpg$/, ""))
                    .sort((a, b) => a.localeCompare(b, undefined, { sensitivity: "base" }))
            }
        }
        onExited: code => {
            root.available = code === 0
            if (code !== 0) root.entries = []
            root.loaded = true
        }
    }

    // Copy an entry's password (first line) or username (a "user:",
    // "username:", "login:" or "email:" line).
    function copy(name, field) {
        if (!entries.includes(name)) return
        // A new copy replaces one still held: stop that first, then start
        // this one once it has exited.
        if (holder.running) {
            queued = { name, field }
            holder.cleared = true
            holder.running = false
            return
        }
        holder.name = name
        holder.field = field
        holder.command = ["bash", "-c", field === "user" ? copyUser : copyPassword, "bash", name]
        holder.running = true
    }
    property var queued: null

    // The value is held in a bash variable and handed to wl-copy through a
    // pipe (printf is a builtin, so it never shows in a process list).
    // "copied" on stdout marks the decrypt done. wl-copy then stays in the
    // foreground while it owns the clipboard: when something else is
    // copied it exits; when the clear timer stops it, the clipboard
    // empties. Exit 3: nothing to copy (no username line).
    readonly property string copyPassword: '
        set -o pipefail
        value=$(pass show -- "$1" | head -n 1) || exit 1
        [ -n "$value" ] || exit 3
        echo copied
        exec wl-copy --foreground --sensitive < <(printf %s "$value")'
    readonly property string copyUser: '
        set -o pipefail
        value=$(pass show -- "$1" | sed -nE "s/^(user|username|login|email):[[:space:]]*//Ip" | head -n 1) || exit 1
        [ -n "$value" ] || exit 3
        echo copied
        exec wl-copy --foreground --sensitive < <(printf %s "$value")'

    Process {
        id: holder
        property string name
        property string field
        // Set when clearNow() stops it, so that isn't taken for a failure.
        property bool cleared: false
        readonly property string fieldName: field === "user" ? "username" : "password"

        stdout: SplitParser {
            onRead: line => {
                if (line !== "copied") return
                root.onClipboard = { name: holder.name, field: holder.field }
                root.copied(holder.name, holder.fieldName)
                if (root.clearSeconds > 0) clear.restart()
            }
        }
        onExited: code => {
            root.checkLock()
            clear.stop()
            const wasCopied = root.onClipboard !== null
            root.onClipboard = null
            // 0: something else was copied. Stopped after copying: cleared.
            if (!wasCopied && !cleared) root.failed(name, code === 3 ? "no " + fieldName : fieldName)
            cleared = false
            if (root.queued) {
                const next = root.queued
                root.queued = null
                root.copy(next.name, next.field)
            }
        }
    }

    // Changing the store ------------------------------------------------
    //
    // pass commits each change to the store's git repo (not pushed).

    // Folders in the store ("home", "home/router").
    readonly property var folders: {
        const set = new Set()
        for (const name of entries) {
            const parts = name.split("/")
            for (let i = 1; i < parts.length; i++) set.add(parts.slice(0, i).join("/"))
        }
        return Array.from(set)
    }

    // Why `name` can't be a new entry's name, or "" if it can.
    function nameProblem(name) {
        if (name === "") return "Give it a name"
        if (/[\n\r\t]/.test(name)) return "No tabs or line breaks"
        if (name.startsWith("/") || name.endsWith("/") || name.includes("//")) return "No slash at the start or end, or two in a row"
        if (name.split("/").some(part => part.startsWith("."))) return "No part can start with a dot"
        if (entries.includes(name)) return "There's already an entry by that name"
        if (folders.includes(name)) return "There's already a folder by that name"
        if (entries.some(e => name.startsWith(e + "/"))) return "An entry can't also be a folder"
        return ""
    }

    // New entry: the password (typed, or generated: `length` characters,
    // letters and digits, plus punctuation with `symbols`), then a
    // "user:" line if `user` isn't empty. With `copyAfter` its password
    // is copied once saved.
    function add(name, user, typed, length, symbols, copyAfter) {
        if (nameProblem(name) !== "") return
        // The typed password goes to the script on stdin, never on its
        // command line; for a generated one stdin is just empty.
        run("add", name, addScript, [name, user, typed === null ? String(length) : "",
                                     symbols ? "1" : ""], (typed ?? "") + "\n",
            copyAfter ? () => root.copy(name, "password") : null)
    }
    readonly property string addScript: '
        set -o pipefail
        name=$1 user=$2 length=$3 symbols=$4
        IFS= read -r value
        if [ -n "$length" ]; then
            chars="[:alnum:]"; [ -n "$symbols" ] && chars="[:punct:][:alnum:]"
            value=$(LC_ALL=C tr -dc "$chars" < /dev/urandom | head -c "$length")
        fi
        [ -n "$value" ] || { echo "No password" >&2; exit 3; }
        { printf "%s\\n" "$value"; if [ -n "$user" ]; then printf "user: %s\\n" "$user"; fi; } |
            pass insert --multiline --force -- "$name" > /dev/null'

    // Rename or move (a "/" in the new name puts it in that folder).
    function rename(name, newName) {
        if (!entries.includes(name) || nameProblem(newName) !== "") return
        run("rename", name, 'pass mv -- "$1" "$2" > /dev/null', [name, newName], "", null, newName)
    }

    // Delete from the store (it stays in the git history).
    function remove(name) {
        if (!entries.includes(name)) return
        run("delete", name, 'pass rm --force -- "$1" > /dev/null', [name], "", null)
    }

    // Edit the whole entry in a terminal: pass decrypts it to a private
    // file in /dev/shm and removes it after. Uses $VISUAL / $EDITOR, or
    // Helix ("helix" on Arch, "hx" elsewhere).
    function edit(name) {
        if (!entries.includes(name)) return
        Quickshell.execDetached(Terminal.wrap(["bash", "-c", '
            export EDITOR="${VISUAL:-${EDITOR:-$(command -v helix || command -v hx || echo vi)}}"
            pass edit -- "$1" || { echo; read -rp "Press Enter to close"; }', "bash", name]))
    }

    // One store change at a time: { action, name, script, args, input,
    // then, newName }
    property var ops: []
    function run(action, name, script, args, input, then, newName) {
        ops = ops.concat([{ action, name, script, args, input, then, newName }])
        if (!op.running) nextOp()
    }
    function nextOp() {
        if (ops.length === 0) return
        const [next, ...rest] = ops
        ops = rest
        op.current = next
        op.command = ["bash", "-c", next.script, "bash", ...next.args]
        op.running = true
    }
    Process {
        id: op
        property var current
        stdinEnabled: true
        stderr: StdioCollector { id: opErr }
        onStarted: {
            write(current.input)
            // Close stdin so the script's read (and pass) see the end.
            stdinEnabled = false
        }
        onExited: code => {
            stdinEnabled = true
            const done = current
            current = null
            root.refresh()
            if (code === 0) {
                root.changed(done.action, done.name, done.newName ?? "")
                if (done.then) done.then()
            } else {
                root.changeFailed(done.action, done.name, opErr.text.trim().split("\n").pop() ?? "")
            }
            root.nextOp()
        }
    }

    // After add, rename or delete (newName only for rename).
    signal changed(string action, string name, string newName)
    signal changeFailed(string action, string name, string error)

    onChanged: (action, name, newName) =>
        notify(action === "add" ? "Saved" : action === "rename" ? "Renamed" : "Deleted",
               action === "rename" ? `${name} → ${newName}` : name)
    onChangeFailed: (action, name, error) =>
        notify(`Couldn't ${action === "add" ? "save" : action} ${name}`, error)

    // A short notification for each copy or failure, since the popup has
    // closed by then.
    onCopied: (name, field) => notify(`Copied ${field}`,
        clearSeconds > 0 ? `${name} · clears in ${clearSeconds} s` : name)
    onFailed: (name, reason) => notify(reason.startsWith("no ") ? `No ${reason.slice(3)}` : `Couldn't copy ${reason}`,
        reason.startsWith("no ") ? `${name} has no user, username, login or email line` : `${name}: not decrypted`)
    function notify(summary, body) {
        notifier.command = ["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            "Passwords", "0", "dialog-password", summary, body,
            "[]", '{"transient": <true>}', "4000"]
        notifier.running = true
    }
    Process { id: notifier }

    Timer {
        id: clear
        interval: root.clearSeconds * 1000
        onTriggered: root.clearNow()
    }

    // Empty the clipboard now, if it still holds the copy.
    function clearNow() {
        if (!holder.running) return
        holder.cleared = true
        holder.running = false
    }
}
