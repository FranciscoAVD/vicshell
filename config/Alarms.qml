pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Alarms (a time of day, once or on chosen weekdays) and countdown timers,
// saved to $XDG_STATE_HOME/vicshell/alarms.json. When one is due it rings:
// a critical notification (stays until clicked, shows even under do not
// disturb) with a Snooze action, and a looping sound until acknowledged.
//
// vicshell's notification server can't create notifications itself, so the
// alarm sends its own over D-Bus (gdbus) and watches the server's
// ActionInvoked / NotificationClosed signals while it's ringing.
Singleton {
    id: root

    // Each alarm:
    //   { id, kind: "time" | "timer", label, time: "HH:mm" (time alarms),
    //     days: [0..6] (Sunday = 0; empty = once), minutes (timers),
    //     enabled, nextAt (ms since epoch; when it rings next) }
    readonly property var alarms: adapter.alarms
    readonly property var sorted: alarms.slice().sort((a, b) =>
        (b.enabled - a.enabled) || (a.nextAt - b.nextAt))
    readonly property var next: sorted.find(a => a.enabled) ?? null
    readonly property bool anyEnabled: next !== null

    readonly property int snoozeMinutes: 5
    readonly property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"

    // Notification id -> alarm label, for the alarms ringing right now.
    property var ringing: ({})
    readonly property bool isRinging: Object.keys(ringing).length > 0

    // Editing ------------------------------------------------------------

    function addTime(time, days, label) {
        const a = { id: newId(), kind: "time", label: label || "Alarm", time,
                    days: days.slice().sort(), enabled: true, nextAt: 0 }
        a.nextAt = nextOccurrence(a, Date.now())
        save(alarms.concat([a]))
    }

    function addTimer(minutes, label) {
        save(alarms.concat([{ id: newId(), kind: "timer", label: label || "Timer",
                              minutes, enabled: true, nextAt: Date.now() + minutes * 60000 }]))
    }

    function setEnabled(id, enabled) {
        save(alarms.map(a => {
            if (a.id !== id) return a
            const b = Object.assign({}, a, { enabled })
            if (enabled) b.nextAt = b.kind === "timer"
                ? Date.now() + b.minutes * 60000      // restart the countdown
                : nextOccurrence(b, Date.now())
            return b
        }))
    }

    function remove(id) {
        save(alarms.filter(a => a.id !== id))
    }

    function save(list) {
        adapter.alarms = list
    }

    function newId() {
        return `${Date.now().toString(36)}${Math.floor(Math.random() * 1e6).toString(36)}`
    }

    // The next time (ms) after `from` that a time alarm matches.
    function nextOccurrence(alarm, from) {
        const [h, m] = alarm.time.split(":").map(Number)
        const start = new Date(from)
        for (let d = 0; d <= 7; d++) {
            const t = new Date(start.getFullYear(), start.getMonth(), start.getDate() + d, h, m, 0, 0)
            if (t.getTime() > from && (alarm.days.length === 0 || alarm.days.includes(t.getDay())))
                return t.getTime()
        }
        return from + 7 * 86400000
    }

    // "Once", "Every day", "Weekdays", "Weekends" or "Mon Wed Fri".
    function daysText(days) {
        const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        const key = days.slice().sort().join(",")
        if (days.length === 0) return "Once"
        if (key === "0,1,2,3,4,5,6") return "Every day"
        if (key === "1,2,3,4,5") return "Weekdays"
        if (key === "0,6") return "Weekends"
        // Monday first
        return [1, 2, 3, 4, 5, 6, 0].filter(d => days.includes(d)).map(d => names[d]).join(" ")
    }

    // 3725000 -> "1:02:05", 65000 -> "1:05"
    function formatLeft(ms) {
        const s = Math.max(0, Math.ceil(ms / 1000))
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
        const pad = n => String(n).padStart(2, "0")
        return h > 0 ? `${h}:${pad(m)}:${pad(sec)}` : `${m}:${pad(sec)}`
    }

    // Scheduling ---------------------------------------------------------

    // Every second: ring what's due (including anything that came due while
    // the shell wasn't running), then move each to its next time.
    Timer {
        running: true
        repeat: true
        interval: 1000
        onTriggered: root.check()
    }

    function check() {
        const now = Date.now()
        const due = alarms.filter(a => a.enabled && a.nextAt <= now)
        if (due.length === 0) return
        for (const a of due) ring(a.label, a.kind === "timer" ? `${a.minutes} min timer` : a.time)
        save(alarms
            .filter(a => !(a.kind === "timer" && due.includes(a)))
            .map(a => {
                if (!due.includes(a)) return a
                return a.days.length > 0
                    ? Object.assign({}, a, { nextAt: nextOccurrence(a, now) })
                    : Object.assign({}, a, { enabled: false })
            }))
    }

    // Ringing ------------------------------------------------------------

    // Labels waiting to be sent, one gdbus call at a time.
    property var queue: []

    function ring(label, body) {
        queue = queue.concat([{ label, body }])
        monitor.running = true
        if (!notify.running) sendNext()
    }

    function sendNext() {
        if (queue.length === 0) return
        const [first, ...rest] = queue
        queue = rest
        notify.label = first.label
        notify.command = ["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            "Alarm", "0", "alarm", first.label, first.body,
            // Snooze shows as a zzz icon (the card draws a lone glyph as one).
            `["default", "Dismiss", "snooze", "${Icons.snooze}"]`,
            '{"urgency": <byte 2>}', "0"]
        notify.running = true
    }

    Process {
        id: notify
        property string label
        stdout: StdioCollector {
            // "(uint32 42,)"
            onStreamFinished: {
                const id = (this.text.match(/uint32 (\d+)/) ?? [])[1]
                if (id) root.ringing = Object.assign({}, root.ringing, { [id]: notify.label })
            }
        }
        onExited: root.sendNext()
    }

    // The ringing notifications' clicks and closes. Clicking one runs its
    // default action and closes it; Snooze also closes it.
    Process {
        id: monitor
        command: ["gdbus", "monitor", "--session", "--dest", "org.freedesktop.Notifications"]
        stdout: SplitParser {
            onRead: line => {
                const action = line.match(/ActionInvoked \(uint32 (\d+), '([^']*)'\)/)
                if (action && action[2] === "snooze" && root.ringing[action[1]] !== undefined)
                    root.addTimer(root.snoozeMinutes, root.ringing[action[1]])
                const closed = line.match(/NotificationClosed \(uint32 (\d+),/)
                if (closed && root.ringing[closed[1]] !== undefined) {
                    const r = Object.assign({}, root.ringing)
                    delete r[closed[1]]
                    root.ringing = r
                }
            }
        }
    }

    onIsRingingChanged: if (!isRinging && queue.length === 0) monitor.running = false

    // Loops until every ringing alarm is acknowledged.
    Process {
        running: root.isRinging
        command: ["ffplay", "-nodisp", "-loglevel", "quiet", "-loop", "0", root.sound]
    }

    // Storage ------------------------------------------------------------

    FileView {
        path: Settings.dir + "/alarms.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        // A missing file is fine (no alarms yet), so report other errors only.
        printErrors: false
        onLoadFailed: error => { if (error !== FileViewError.FileNotFound) console.warn("Alarms: couldn't read alarms.json:", FileViewError.toString(error)) }

        JsonAdapter {
            id: adapter
            property var alarms: []
        }
    }
}
