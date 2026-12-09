pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications

// vicshell is the notification daemon: this server owns
// org.freedesktop.Notifications. Every notification is kept (tracked) for
// the notification center until dismissed; new ones also show as toasts
// unless do-not-disturb is on (critical ones always do, as do vicshell's
// own status messages, see status()). Transient notifications leave the
// center once their toast goes.
// (Not named Notifications, which would clash with the module's types.)
Singleton {
    id: root

    readonly property bool dnd: Settings.notifications.doNotDisturb

    // Kept notifications, newest first.
    readonly property var list: server.trackedNotifications.values.slice().reverse()
    readonly property int count: list.length

    // Notifications showing as toasts right now, newest last.
    property var toasts: []
    // When each notification arrived (ms), by id. The protocol has no timestamp.
    property var receivedAt: ({})

    NotificationServer {
        id: server
        // Keep notifications across config reloads.
        keepOnReload: true
        persistenceSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        actionsSupported: true
        imageSupported: true

        onNotification: n => {
            n.tracked = true
            n.closed.connect(() => root.toasts = root.toasts.filter(t => t !== n))
            // After a config reload the kept notifications arrive here
            // again (lastGeneration): keep them, but don't toast them twice.
            if (n.lastGeneration) return
            root.receivedAt[n.id] = Date.now()
            if (!root.dnd || n.urgency === NotificationUrgency.Critical || root.isStatus(n))
                root.toasts = root.toasts.concat([n])
        }
    }

    // Take a toast off screen; the notification stays in the center unless
    // it's transient.
    function hideToast(n) {
        toasts = toasts.filter(t => t !== n)
        if (n.transient) n.dismiss()
    }

    // A short-lived message from vicshell itself, e.g. "Do not disturb on":
    // a transient toast that shows even under do not disturb. Sent over
    // D-Bus like any app's, since the server can't post its own.
    function status(summary, body, icon) {
        statusProcess.command = ["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            "vicshell", "0", icon || "", summary, body || "", "[]",
            '{"transient": <true>, "x-vicshell-status": <true>}', "3000"]
        statusProcess.running = true
    }

    function isStatus(n) {
        return n.appName === "vicshell" && n.transient && !!n.hints["x-vicshell-status"]
    }

    Process { id: statusProcess }

    // A notification from vicshell with actions, e.g. a screenshot's "Open"
    // and "Show in folder". options: { summary, body, icon, image (file
    // path, shown as a preview), actions: [[key, label], …] }. onAction(key)
    // runs when one is clicked. Sent over D-Bus like status().
    property var actionHandlers: ({})   // notification id -> onAction

    function post(options, onAction) {
        const actions = [].concat(...(options.actions ?? []))
        const hints = options.image ? `{"image-path": <${JSON.stringify("file://" + options.image)}>}` : "{}"
        const proc = poster.createObject(root, {
            command: ["gdbus", "call", "--session",
                "--dest", "org.freedesktop.Notifications",
                "--object-path", "/org/freedesktop/Notifications",
                "--method", "org.freedesktop.Notifications.Notify", "--",
                "vicshell", "0", options.icon ?? "", options.summary ?? "", options.body ?? "",
                JSON.stringify(actions), hints, "-1"],
            onAction: onAction ?? null,
        })
        proc.running = true
    }

    // One gdbus call per post; destroys itself when done.
    Component {
        id: poster
        Process {
            id: proc
            property var onAction
            stdout: StdioCollector {
                // "(uint32 42,)"
                onStreamFinished: {
                    const id = (this.text.match(/uint32 (\d+)/) ?? [])[1]
                    if (id && proc.onAction)
                        root.actionHandlers = Object.assign({}, root.actionHandlers, { [id]: proc.onAction })
                }
            }
            onExited: destroy()
        }
    }

    // Clicks and closes of posted notifications, while any await an action.
    Process {
        running: Object.keys(root.actionHandlers).length > 0
        command: ["gdbus", "monitor", "--session", "--dest", "org.freedesktop.Notifications"]
        stdout: SplitParser {
            onRead: line => {
                const action = line.match(/ActionInvoked \(uint32 (\d+), '([^']*)'\)/)
                if (action && root.actionHandlers[action[1]]) root.actionHandlers[action[1]](action[2])
                const closed = line.match(/NotificationClosed \(uint32 (\d+),/)
                if (closed && root.actionHandlers[closed[1]]) {
                    const h = Object.assign({}, root.actionHandlers)
                    delete h[closed[1]]
                    root.actionHandlers = h
                }
            }
        }
    }

    function clearAll() {
        for (const n of server.trackedNotifications.values.slice())
            n.dismiss()
    }

    // The image to show: the notification's image, else its app icon.
    // Paths and URLs are used as is; icon names are looked up in the theme.
    function iconSource(n) {
        const src = n.image || n.appIcon
        if (!src) return n.desktopEntry ? Quickshell.iconPath(n.desktopEntry, true) : ""
        if (src.startsWith("/")) return "file://" + src
        if (src.includes("://")) return src
        return Quickshell.iconPath(src, true)
    }

    // "now", "5m", "2h", or the time of day for older ones.
    function age(n, now) {
        const t = receivedAt[n.id]
        if (!t) return ""
        const mins = Math.floor((now - t) / 60000)
        if (mins < 1) return "now"
        if (mins < 60) return `${mins}m`
        if (mins < 24 * 60) return `${Math.floor(mins / 60)}h`
        return Qt.formatDateTime(new Date(t), "MMM d")
    }
}
