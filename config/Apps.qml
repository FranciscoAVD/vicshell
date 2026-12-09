pragma Singleton

import QtQuick
import Quickshell

// Installed apps (.desktop entries) for the launcher: the list, a ranked
// search and launching.
Singleton {
    id: root

    // Every app that wants to be shown, A–Z.
    readonly property var list: {
        const seen = new Set()
        return DesktopEntries.applications.values
            .filter(e => !e.noDisplay && !seen.has(e.id) && seen.add(e.id))
            .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))
    }

    // Apps matching `query`, best first; all apps A–Z for an empty query.
    function search(query) {
        const q = query.trim().toLowerCase()
        if (q === "") return list
        const scored = []
        for (const e of list) {
            const s = Math.max(
                score(e.name, q, true) * 1.0,
                score(e.genericName, q) * 0.7,
                Math.max(0, ...(e.keywords ?? []).map(k => score(k, q))) * 0.6,
                score(e.comment, q) * 0.4)
            if (s > 0) scored.push({ e, s })
        }
        // Stable sort keeps A–Z among equal scores.
        return scored.sort((a, b) => b.s - a.s).map(x => x.e)
    }

    // How well `text` matches `q` (lowercase), 0 for no match:
    // exact > starts with > a word starts with > contains > (with `fuzzy`,
    // for names only) its letters in order, close together.
    function score(text, q, fuzzy) {
        if (!text) return 0
        const t = text.toLowerCase()
        if (t === q) return 100
        if (t.startsWith(q)) return 90
        if (t.split(/[\s\-_.]+/).some(w => w.startsWith(q))) return 80
        if (t.includes(q)) return 70
        if (!fuzzy || q.length < 2) return 0
        // Fuzzy: every letter of q in order; consecutive letters and word
        // starts count extra. Scores below 60.
        let i = 0, bonus = 0, prev = -2, first = -1
        for (let j = 0; j < t.length && i < q.length; j++) {
            if (t[j] !== q[i]) continue
            if (first < 0) first = j
            if (j === prev + 1) bonus += 2
            if (j === 0 || /[\s\-_.]/.test(t[j - 1])) bonus += 3
            prev = j
            i++
        }
        // Not all found, or spread too thin ("kty" in "kitty" is fine;
        // letters scattered across a long name aren't).
        if (i < q.length || prev - first + 1 > q.length * 2) return 0
        return Math.min(59, 30 + bonus - (t.length - q.length) * 0.1)
    }

    // "kitty" or "kitty.desktop" -> "kitty.desktop"
    function desktopId(id) { return id.endsWith(".desktop") ? id : id + ".desktop" }

    // Start an app, detached so it outlives a shell restart. Terminal apps
    // run in the default terminal (see Terminal).
    function launch(entry) {
        const command = entry.runInTerminal ? Terminal.wrap(entry.command) : entry.command
        Quickshell.execDetached({ command, workingDirectory: entry.workingDirectory || Quickshell.env("HOME") })
    }
}
