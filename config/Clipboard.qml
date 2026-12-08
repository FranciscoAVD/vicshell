pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Clipboard history, kept by cliphist. While Settings.clipboard.record is
// on, vicshell runs the watchers that store every copy (text and images);
// the popup lists them (refresh()), copies one back (copy()), and deletes
// one or all. Password managers mark their copies sensitive, which
// cliphist doesn't store.
Singleton {
    id: root

    // Newest first: { id, line (as cliphist lists it), text,
    //   image: { size, format, width, height } or null }
    property var entries: []
    property bool loaded: false

    readonly property bool recording: Settings.clipboard.record
    readonly property int maxItems: Settings.clipboard.maxItems

    // Decoded images for thumbnails: id -> file URL.
    property var thumbs: ({})
    readonly property string thumbDir:
        (Quickshell.env("XDG_RUNTIME_DIR") || "/tmp") + "/vicshell/clipboard"

    // Watchers -----------------------------------------------------------

    Process {
        running: root.recording
        command: ["wl-paste", "--type", "text", "--watch", "cliphist", "-max-items", String(root.maxItems), "store"]
    }
    Process {
        running: root.recording
        command: ["wl-paste", "--type", "image", "--watch", "cliphist", "-max-items", String(root.maxItems), "store"]
    }

    // Listing ------------------------------------------------------------

    function refresh() { list.running = true }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = this.text.split("\n").filter(l => l.includes("\t")).map(root.parse)
                root.loaded = true
            }
        }
        // Before the first copy there's no database: an empty history.
        stderr: StdioCollector {}
        onExited: code => { if (code !== 0) { root.entries = []; root.loaded = true } }
    }

    // "12\thello" or "13\t[[ binary data 12 KiB png 800x600 ]]"
    function parse(line) {
        const tab = line.indexOf("\t")
        const id = line.slice(0, tab), text = line.slice(tab + 1)
        const m = text.match(/^\[\[ binary data (.+?) (\w+) (\d+)x(\d+) \]\]$/)
        return {
            id, line, text,
            image: m ? { size: m[1], format: m[2], width: Number(m[3]), height: Number(m[4]) } : null,
        }
    }

    function validId(id) { return /^\d+$/.test(id) }

    // Actions ------------------------------------------------------------

    // Put an entry back on the clipboard.
    function copy(id) {
        if (!validId(id)) return
        run(`cliphist decode ${id} | wl-copy`, false)
    }

    function remove(entry) {
        if (!validId(entry.id)) return
        // cliphist delete reads the entry's list line on stdin.
        run(`printf '%s\\n' "$1" | cliphist delete`, true, entry.line)
    }

    function wipe() {
        thumbs = ({})
        run(`cliphist wipe; rm -rf '${thumbDir}'`, true)
    }

    // Queue of shell commands, run one at a time: [script, refreshAfter, arg]
    property var queue: []
    function run(script, refreshAfter, arg) {
        queue = queue.concat([[script, refreshAfter, arg ?? ""]])
        if (!action.running) next()
    }
    function next() {
        if (queue.length === 0) return
        const [[script, refreshAfter, arg], ...rest] = queue
        queue = rest
        action.refreshAfter = refreshAfter
        action.command = ["sh", "-c", script, "sh", arg]
        action.running = true
    }
    Process {
        id: action
        property bool refreshAfter: false
        onExited: {
            if (refreshAfter) root.refresh()
            root.next()
        }
    }

    // Thumbnails ---------------------------------------------------------

    // Decode an image entry once, then thumbs[id] is its file.
    property var pending: []
    function thumbnail(entry) {
        if (!entry.image || !validId(entry.id) || entry.id in thumbs || pending.includes(entry.id)) return
        pending = pending.concat([entry.id])
        if (!decoder.running) decodeNext()
    }
    function decodeNext() {
        if (pending.length === 0) return
        const id = pending[0]
        const entry = entries.find(e => e.id === id)
        const file = `${thumbDir}/${id}.${entry?.image?.format ?? "png"}`
        decoder.id = id
        decoder.file = file
        decoder.command = ["sh", "-c", `mkdir -p '${thumbDir}' && cliphist decode ${id} > "$1"`, "sh", file]
        decoder.running = true
    }
    Process {
        id: decoder
        property string id
        property string file
        onExited: code => {
            if (code === 0) root.thumbs = Object.assign({}, root.thumbs, { [id]: "file://" + file })
            root.pending = root.pending.filter(p => p !== id)
            root.decodeNext()
        }
    }
}
