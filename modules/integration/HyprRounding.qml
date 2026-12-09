import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keeps Hyprland's window rounding on the Corners setting. Hyprland reads
// Settings.appearance.cornerRadius from settings.json itself
// (hypr/conf/look-and-feel.lua), but only when its config loads: so on
// start and after the setting changes, if Hyprland's rounding differs,
// reload its config (config-only: monitors are left alone).
Scope {
    id: root

    readonly property int radius: Math.max(0, Settings.appearance.cornerRadius)

    // Wait for Settings to write the change to settings.json (and for quick
    // successive picks to settle) before Hyprland reads it.
    onRadiusChanged: settle.restart()
    Timer {
        id: settle
        interval: 500
        onTriggered: query.running = true
    }
    Component.onCompleted: settle.restart()

    Process {
        id: query
        command: ["hyprctl", "getoption", "decoration:rounding", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let current = NaN
                try { current = JSON.parse(this.text).int } catch (e) {}
                if (current !== root.radius) reload.running = true
            }
        }
    }
    Process {
        id: reload
        command: ["hyprctl", "reload", "config-only"]
        onExited: code => { if (code !== 0) console.warn(`HyprRounding: hyprctl reload exited with ${code}`) }
    }
}
