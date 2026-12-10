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
