pragma Singleton

import Quickshell
import Quickshell.Services.SystemTray

// The apps in the system tray. SystemTray makes vicshell the session's tray
// the first time it's used, so go through this: with the widget turned off
// it's never touched, and apps don't hide in a tray nobody can see. (Turned
// off while running, vicshell stays the tray until it restarts.)
Singleton {
    readonly property var items: Settings.loaded && (Settings.bar.widgets.tray ?? true)
        ? SystemTray.items.values : []
    readonly property bool attention: items.some(needsAttention)

    function needsAttention(item) { return item.status === Status.NeedsAttention }
}
