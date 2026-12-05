pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Alarms (a time of day, once or on chosen weekdays) and countdown timers,
// saved to $XDG_STATE_HOME/vicshell/alarms.json. When one is due it rings:
// a critical notification (stays until clicked, shows even under do not
// disturb) and a looping sound until acknowledged. Alarms can offer a
// snooze action, which rings them again a few minutes later.
//
// vicshell's notification server can't create notifications itself, so the
// alarm sends its own over D-Bus (gdbus) and watches the server's
// ActionInvoked / NotificationClosed signals while it's ringing.
Singleton {
    id: root

    // Alarms: { id, label, time: "HH:mm", days: [0..6] (Sunday = 0; empty =
    //   once), snooze (offers snooze when ringing), enabled,
    //   nextAt (ms since epoch), snoozeUntil (ms, 0 when not snoozed) }
    readonly property var alarms: adapter.alarms
    // Earliest time of day first, like a clock app.
    readonly property var sortedAlarms: alarms.slice().sort((a, b) => a.time.localeCompare(b.time))

    // Timers: { id, label, duration (s), paused,
    //   endsAt (ms, while running), remaining (ms, while paused) }
    readonly property var timers: adapter.timers
    // Recently started durations, newest first: [{ duration, label }],
    // up to Settings.alarms.recentTimers
    readonly property var recents: adapter.recents.slice(0, maxRecents)

    readonly property bool anyEnabled: alarms.some(a => a.enabled || a.snoozeUntil > 0) || timers.length > 0

    readonly property int snoozeMinutes: Settings.alarms.snoozeMinutes
    readonly property int maxRecents: Settings.alarms.recentTimers
    readonly property string sound: Settings.alarms.sound

    // Notification id -> { kind: "alarm" | "timer", id, label }, for what's
    // ringing right now.
    property var ringing: ({})
    readonly property bool isRinging: Object.keys(ringing).length > 0

    // Alarms -------------------------------------------------------------

    // fields: { time, days, label, snooze }
    function addAlarm(fields) {
        const a = Object.assign({ id: newId(), label: "", days: [], snooze: true },
                                fields, { enabled: true, snoozeUntil: 0 })
        a.days = a.days.slice().sort()
        a.nextAt = nextOccurrence(a, Date.now())
        adapter.alarms = alarms.concat([a])
    }

    // Edit an alarm; saving one turns it on, as in a clock app.
    function updateAlarm(id, fields) {
        adapter.alarms = alarms.map(a => {
            if (a.id !== id) return a
            const b = Object.assign({}, a, fields, { enabled: true, snoozeUntil: 0 })
            b.days = b.days.slice().sort()
            b.nextAt = nextOccurrence(b, Date.now())
            return b
        })
    }

    function setEnabled(id, enabled) {
        adapter.alarms = alarms.map(a => a.id !== id ? a : Object.assign({}, a, {
            enabled,
            snoozeUntil: 0,
            nextAt: enabled ? nextOccurrence(a, Date.now()) : a.nextAt,
        }))
    }

    function removeAlarm(id) {
        adapter.alarms = alarms.filter(a => a.id !== id)
    }

    // The next time (ms) after `from` that an alarm matches.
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

    // "Never", "Every day", "Weekdays", "Weekends" or "Mon Wed Fri".
    function daysText(days) {
        const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]
        const key = days.slice().sort().join(",")
        if (days.length === 0) return "Never"
        if (key === "0,1,2,3,4,5,6") return "Every day"
        if (key === "1,2,3,4,5") return "Weekdays"
        if (key === "0,6") return "Weekends"
        // In week order (Settings.clock.weekStart)
        return Settings.weekDays.filter(d => days.includes(d)).map(d => names[d]).join(" ")
    }

    // "19:05" -> "19:05", or "7:05 PM" with the 12-hour clock.
    function formatTime(time) {
        if (Settings.clock.use24h) return time
        const [h, m] = time.split(":").map(Number)
        return `${h % 12 || 12}:${String(m).padStart(2, "0")} ${h < 12 ? "AM" : "PM"}`
    }

    // Timers -------------------------------------------------------------

    function startTimer(seconds, label) {
        seconds = Math.round(seconds)
        if (!(seconds > 0)) return
        adapter.timers = timers.concat([{ id: newId(), label: label || "", duration: seconds,
                                          paused: false, endsAt: Date.now() + seconds * 1000, remaining: 0 }])
        adapter.recents = [{ duration: seconds, label: label || "" }]
            .concat(adapter.recents.filter(r => r.duration !== seconds || r.label !== (label || "")))
            .slice(0, maxRecents)
    }

    function pauseTimer(id) {
        adapter.timers = timers.map(t => t.id !== id || t.paused ? t
            : Object.assign({}, t, { paused: true, remaining: Math.max(0, t.endsAt - Date.now()) }))
    }

    function resumeTimer(id) {
        adapter.timers = timers.map(t => t.id !== id || !t.paused ? t
            : Object.assign({}, t, { paused: false, endsAt: Date.now() + t.remaining }))
    }

    function cancelTimer(id) {
        adapter.timers = timers.filter(t => t.id !== id)
    }

    // Time left (ms) on a timer at `now`.
    function timeLeft(timer, now) {
        return timer.paused ? timer.remaining : Math.max(0, timer.endsAt - now)
    }

    // Seconds -> "1:02:05" or "5:00"
    function formatDuration(seconds) {
        const s = Math.max(0, Math.ceil(seconds))
        const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), sec = s % 60
        const pad = n => String(n).padStart(2, "0")
        return h > 0 ? `${h}:${pad(m)}:${pad(sec)}` : `${m}:${pad(sec)}`
    }

    // Seconds -> "1 hr 30 min", "5 min", "45 sec"
    function durationText(seconds) {
        const h = Math.floor(seconds / 3600), m = Math.floor(seconds % 3600 / 60), s = seconds % 60
        return [h ? `${h} hr` : "", m ? `${m} min` : "", s ? `${s} sec` : ""].filter(x => x).join(" ") || "0 sec"
    }

    function newId() {
        return `${Date.now().toString(36)}${Math.floor(Math.random() * 1e6).toString(36)}`
    }

    // Scheduling ---------------------------------------------------------

    // Every second: ring what's due (including anything that came due while
    // the shell wasn't running).
    Timer {
        running: true
        repeat: true
        interval: 1000
        onTriggered: root.check()
    }

    function check() {
        const now = Date.now()

        const dueAlarms = alarms.filter(a => (a.enabled && a.nextAt <= now)
                                          || (a.snoozeUntil > 0 && a.snoozeUntil <= now))
        if (dueAlarms.length > 0) {
            for (const a of dueAlarms)
                ring({ kind: "alarm", id: a.id, label: a.label || "Alarm", body: formatTime(a.time), snooze: a.snooze })
            adapter.alarms = alarms.map(a => {
                if (!dueAlarms.includes(a)) return a
                const b = Object.assign({}, a, { snoozeUntil: 0 })
                if (a.enabled && a.nextAt <= now) {
                    // Repeating alarms move to their next day; one-time ones turn off.
                    if (a.days.length > 0) b.nextAt = nextOccurrence(a, now)
                    else b.enabled = false
                }
                return b
            })
        }

        const dueTimers = timers.filter(t => !t.paused && t.endsAt <= now)
        if (dueTimers.length > 0) {
            for (const t of dueTimers)
                ring({ kind: "timer", id: t.id, label: t.label || "Timer",
                       body: `${durationText(t.duration)} timer`, snooze: false })
            adapter.timers = timers.filter(t => !dueTimers.includes(t))
        }
    }

    // Snooze: ring the alarm again in a few minutes.
    function snooze(alarmId) {
        adapter.alarms = alarms.map(a => a.id !== alarmId ? a
            : Object.assign({}, a, { snoozeUntil: Date.now() + snoozeMinutes * 60000 }))
    }

    // Ringing ------------------------------------------------------------

    // Waiting to be sent, one gdbus call at a time.
    property var queue: []

    // entry: { kind, id, label, body, snooze }
    function ring(entry) {
        queue = queue.concat([entry])
        monitor.running = true
        if (!notify.running) sendNext()
    }

    function sendNext() {
        if (queue.length === 0) return
        const [entry, ...rest] = queue
        queue = rest
        notify.entry = entry
        // Snooze shows as a zzz icon (the card draws a lone glyph as one).
        const actions = entry.snooze ? `["default", "Dismiss", "snooze", "${Icons.snooze}"]`
                                     : `["default", "Dismiss"]`
        notify.command = ["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            entry.kind === "timer" ? "Timer" : "Alarm", "0", "alarm", entry.label, entry.body,
            actions, '{"urgency": <byte 2>}', "0"]
        notify.running = true
    }

    Process {
        id: notify
        property var entry
        stdout: StdioCollector {
            // "(uint32 42,)"
            onStreamFinished: {
                const id = (this.text.match(/uint32 (\d+)/) ?? [])[1]
                if (id) root.ringing = Object.assign({}, root.ringing, { [id]: notify.entry })
            }
        }
        onExited: root.sendNext()
    }

    // The ringing notifications' clicks and closes. Clicking one runs its
    // default action and closes it; snoozing also closes it.
    Process {
        id: monitor
        command: ["gdbus", "monitor", "--session", "--dest", "org.freedesktop.Notifications"]
        stdout: SplitParser {
            onRead: line => {
                const action = line.match(/ActionInvoked \(uint32 (\d+), '([^']*)'\)/)
                if (action && action[2] === "snooze" && root.ringing[action[1]]?.kind === "alarm")
                    root.snooze(root.ringing[action[1]].id)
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

    // Loops until everything ringing is acknowledged.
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
        // A missing file is fine (nothing set yet), so report other errors only.
        printErrors: false
        onLoadFailed: error => { if (error !== FileViewError.FileNotFound) console.warn("Alarms: couldn't read alarms.json:", FileViewError.toString(error)) }

        JsonAdapter {
            id: adapter
            property var alarms: []
            property var timers: []
            property var recents: []
        }
    }
}
