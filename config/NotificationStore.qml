pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// vicshell is the notification daemon: this server owns
// org.freedesktop.Notifications. Every notification is kept (tracked) for
// the notification center until dismissed; new ones also show as toasts
// unless do-not-disturb is on (critical ones always do).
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
            n.closed.connect(() => root.hideToast(n))
            // After a config reload the kept notifications arrive here
            // again (lastGeneration): keep them, but don't toast them twice.
            if (n.lastGeneration) return
            root.receivedAt[n.id] = Date.now()
            if (!root.dnd || n.urgency === NotificationUrgency.Critical)
                root.toasts = root.toasts.concat([n])
        }
    }

    // Take a toast off screen; the notification stays in the center.
    function hideToast(n) {
        toasts = toasts.filter(t => t !== n)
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
