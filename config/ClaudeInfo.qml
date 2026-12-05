pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Claude Code's model and usage for the AI widget, from
// scripts/claude-usage.py (local files only): the model of the newest reply
// (or settings.json's model when one is set) and this week's tokens, per
// day and per model. Refreshed on open and every minute while `active`
// (the popup is open).
Singleton {
    id: root

    property bool active: false
    property var data: null

    readonly property bool loaded: data !== null
    readonly property string modelId: data?.configuredModel || data?.latestModel || ""
    readonly property string model: modelLabel(modelId)
    readonly property real lastUsed: data?.latestAt ?? 0
    readonly property string subscription: data?.subscription ?? ""
    // Token totals ({ input, output, cacheWrite, cacheRead }) for each day
    // of this week, from Settings.clock.weekStart; `today` indexes it.
    readonly property var days: data?.days ?? []
    readonly property int today: data?.today ?? -1
    readonly property var week: data?.week ?? null
    // model id -> totals, this week
    readonly property var models: data?.models ?? ({})

    function refresh() {
        if (!fetch.running) fetch.running = true
    }

    // A new week start regroups the days.
    Connections {
        target: Settings.clock
        function onWeekStartChanged() { if (root.active) root.refresh() }
    }

    Timer {
        running: root.active
        repeat: true
        triggeredOnStart: true
        interval: 60000
        onTriggered: root.refresh()
    }

    Process {
        id: fetch
        command: ["python3", Quickshell.shellPath("scripts/claude-usage.py"),
                  "--week-start", Settings.clock.weekStart]
        stdout: StdioCollector {
            onStreamFinished: {
                try { root.data = JSON.parse(this.text) }
                catch (e) { console.warn("ClaudeInfo: couldn't read usage:", e) }
            }
        }
    }

    // "claude-opus-5-5" -> "Opus 5.5"; "claude-sonnet-5-5-20261001" ->
    // "Sonnet 5.5"; aliases like "opus" -> "Opus"; anything else as is.
    function modelLabel(id) {
        if (!id) return "Default"
        const cap = s => s.charAt(0).toUpperCase() + s.slice(1)
        const m = id.match(/^claude-([a-z]+)-(\d+)(?:-(\d{1,2}))?(?:-\d{8})?(\[1m\])?$/)
        if (m) return `${cap(m[1])} ${m[2]}${m[3] ? "." + m[3] : ""}${m[4] ? " (1M)" : ""}`
        if (/^[a-z]+$/.test(id)) return cap(id)
        return id
    }

    // All tokens in a window's totals.
    function total(t) {
        return t ? t.input + t.output + t.cacheWrite + t.cacheRead : 0
    }

    // 1234567 -> "1.2M", 34500 -> "34.5K"
    function formatTokens(n) {
        if (n >= 1e9) return `${(n / 1e9).toFixed(1)}B`
        if (n >= 1e6) return `${(n / 1e6).toFixed(1)}M`
        if (n >= 1e3) return `${(n / 1e3).toFixed(1)}K`
        return `${n}`
    }

    // ms ago -> "just now", "3 min ago", "2 hr ago", "Tue"
    function agoText(ms, now) {
        const s = (now - ms) / 1000
        if (s < 60) return "just now"
        if (s < 3600) return `${Math.floor(s / 60)} min ago`
        if (s < 86400) return `${Math.floor(s / 3600)} hr ago`
        return Qt.formatDateTime(new Date(ms), "ddd")
    }
}
