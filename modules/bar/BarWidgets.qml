pragma Singleton

import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.bar.components

// Every bar widget, once. The bar (buttons and popups), the widget launcher
// and Settings > Widgets are built from this list. To add a widget, write
// its button and popup (and settings rows, if any) in components/ and add
// a BarWidget here, in the order it should appear.
Singleton {
    id: root

    readonly property list<BarWidget> all: [
        BarWidget {
            key: "calendar"; name: "Calendar"; detail: "The month, and today's date"
            icon: Icons.calendar
            fixed: true
            button: Component { IconButton { icon: Icons.calendar } }
            popup: Component { Calendar {} }
        },
        BarWidget {
            key: "ai"; name: "AI"; detail: "Claude Code's model and token use"
            icon: Icons.ai
            drawer: true
            button: Component { ClaudeButton {} }
            popup: Component { ClaudePopup {} }
        },
        BarWidget {
            key: "system"; name: "System"; detail: "CPU, memory, disk and GPU"
            icon: Icons.memory
            button: Component { SystemButton {} }
            popup: Component { SystemPopup {} }
            settings: Component { SystemSettings {} }
        },
        BarWidget {
            key: "network"; name: "Network"; detail: "Connection and Wi-Fi networks"
            icon: Icons.wifi4
            button: Component { NetworkButton {} }
            popup: Component { NetworkPopup {} }
        },
        BarWidget {
            key: "capture"; name: "Screen capture"; detail: "Screenshots and recordings"
            icon: Icons.camera
            drawer: true
            attention: Capture.recording
            attentionNote: "while recording"
            button: Component { CaptureButton {} }
            popup: Component { CapturePopup {} }
            settings: Component { CaptureSettings {} }
        },
        BarWidget {
            key: "clipboard"; name: "Clipboard"; detail: "What you've copied"
            icon: Icons.clipboard
            drawer: true
            button: Component { ClipboardButton {} }
            popup: Component { ClipboardPopup {} }
            settings: Component { ClipboardSettings {} }
        },
        BarWidget {
            key: "pass"; name: "Passwords"; detail: "Copy, add and edit passwords"
            icon: Icons.key
            drawer: true
            available: Pass.available
            button: Component { PassButton {} }
            popup: Component { PassPopup {} }
            settings: Component { PassSettings {} }
        },
        BarWidget {
            key: "containers"; name: "Containers"; detail: "Docker containers"
            icon: Icons.docker
            drawer: true
            button: Component { ContainersButton {} }
            popup: Component { ContainersPopup {} }
        },
        BarWidget {
            key: "alarms"; name: "Alarms"; detail: "Alarms and timers"
            icon: Icons.clock
            drawer: true
            attention: Alarms.isRinging
            attentionNote: "while one rings"
            button: Component { AlarmsButton {} }
            popup: Component { AlarmPopup {} }
            settings: Component { AlarmSettings {} }
        },
        BarWidget {
            key: "windows"; name: "Open apps"; detail: "Open windows, on every workspace"
            icon: Icons.window
            atStart: true
            available: Windows.all.length > 0
            button: Component { WindowsButton {} }
            popup: Component { WindowsPopup {} }
        },
        BarWidget {
            key: "tray"; name: "Tray"; detail: "Apps running in the background"
            icon: Icons.tray
            atStart: true
            available: Tray.items.length > 0
            attention: Tray.attention
            attentionNote: "when an app in it wants attention"
            button: Component { TrayButton {} }
            popup: Component { TrayPopup {} }
        },
        BarWidget {
            key: "notifications"; name: "Notifications"; detail: "Recent notifications"
            icon: Icons.bell
            button: Component { NotificationButton {} }
            popup: Component { NotificationCenter {} }
        }
    ]

    function find(key) { return all.find(w => w.key === key) ?? null }

    // Turned on in Settings > Widgets (on by default).
    function isOn(w) { return w.fixed || (Settings.bar.widgets[w.key] ?? true) }
    // On, and with something to show.
    function shown(w) { return isOn(w) && w.available }
    // Set to live in the drawer rather than on the bar.
    function inDrawer(w) { return Settings.bar.drawer[w.key] ?? w.drawer }
    // A button in the bar's widget column: on, and not in the drawer
    // unless it needs attention.
    function onBar(w) { return !w.fixed && shown(w) && (!inDrawer(w) || w.attention) }

    // Shown widgets kept off the bar (the bar's widgets button needs some).
    readonly property int drawerCount: all.filter(w => !w.fixed && shown(w) && !onBar(w)).length

    // Settings > Widgets. Assign a fresh map so bindings see the change.
    function setOn(key, on) { Settings.bar.widgets = Object.assign({}, Settings.bar.widgets, { [key]: on }) }
    function setDrawer(key, on) { Settings.bar.drawer = Object.assign({}, Settings.bar.drawer, { [key]: on }) }
}
