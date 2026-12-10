import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.bar.components

// The bar, on the screen edge set in Settings.bar.position (top, bottom,
// left or right). Floating: a gap to the screen edges, rounded corners and
// a full border. Stuck: flush with the edge, square, with a border only on
// the side facing the windows. On left/right the groups stack vertically.
PanelWindow {
    id: bar

    signal openSettings()
    signal openLauncher()

    readonly property string position:
        ["top", "bottom", "left", "right"].includes(Settings.bar.position)
            ? Settings.bar.position : "bottom"
    readonly property bool vertical: position === "left" || position === "right"
    readonly property bool floating: Settings.bar.floating
    // Grows with the text size setting, so larger text still fits.
    readonly property int thickness: Math.round(42 * Theme.textScale)

    // The bar's own edge plus the two perpendicular ones.
    anchors {
        top: position !== "bottom"
        bottom: position !== "top"
        left: position !== "right"
        right: position !== "left"
    }
    color: "transparent"
    // Named for Hyprland's layer rules (blur behind the bar).
    WlrLayershell.namespace: "vicshell-bar"

    // Floating: the same gap to the screen edges as Hyprland's windows
    // (general:gaps_out). The bar stays hidden until that's been read, so it
    // never appears at a guessed gap first. Quickshell counts these margins
    // in the space Hyprland reserves for the bar.
    visible: HyprConfig.ready
    margins {
        top: floating && anchors.top ? HyprConfig.gapsOut.top : 0
        bottom: floating && anchors.bottom ? HyprConfig.gapsOut.bottom : 0
        left: floating && anchors.left ? HyprConfig.gapsOut.left : 0
        right: floating && anchors.right ? HyprConfig.gapsOut.right : 0
    }

    implicitHeight: vertical ? 0 : thickness
    implicitWidth: vertical ? thickness : 0

    Box {
        id: barBox
        anchors.fill: parent
        color: Theme.surface(Theme.activePalette.background)
        radius: bar.floating ? Look.radius.surface : 0
        border.width: bar.floating ? Look.borderWidth : 0
        border.color: Theme.activePalette.border

        // The side groups are placed with x/y rather than anchors: anchors
        // that switch with the orientation don't release cleanly when the
        // bar moves edge at runtime and leave the groups stuck.
        // Start of the bar: left (horizontal) or top (vertical).
        FlexStack {
            vertical: bar.vertical
            x: bar.vertical ? (parent.width - width) / 2 : 0
            y: bar.vertical ? 0 : (parent.height - height) / 2
            gap: Look.gap.group

            // Opens the app launcher.
            IconButton {
                icon: Icons.arch
                size: "lg"
                color: Theme.activePalette.primary
                onClicked: bar.openLauncher()
            }
            Workspaces { vertical: bar.vertical }
        }

        // Anchored rather than in the side groups so it stays centred on
        // the bar regardless of how long Workspaces gets.
        FlexStack {
            vertical: bar.vertical
            anchors.centerIn: parent
            gap: Look.gap.group

            ClockIcons {
                vertical: bar.vertical
                onCalendarClicked: bar.togglePopup(calendar)
            }
            CurrentDate { vertical: bar.vertical }
            Clock { vertical: bar.vertical }
        }

        // End of the bar: right (horizontal) or bottom (vertical). Three
        // groups, the widgets, settings, then power, with dividers between.
        FlexStack {
            vertical: bar.vertical
            x: bar.vertical ? (parent.width - width) / 2 : parent.width - width
            y: bar.vertical ? parent.height - height : (parent.height - height) / 2
            gap: Look.gap.section

            // Widgets: those on the bar, then the drawer button
            FlexStack {
                vertical: bar.vertical
                gap: Look.gap.group

                ClaudeButton {
                    visible: bar.onBar("ai")
                    onClicked: bar.togglePopup(claude)
                }
                SystemButton {
                    visible: bar.onBar("system")
                    onClicked: bar.togglePopup(system)
                }
                NetworkButton {
                    visible: bar.onBar("network")
                    onClicked: bar.togglePopup(network)
                }
                CaptureButton {
                    visible: bar.onBar("capture")
                    onClicked: bar.togglePopup(capture)
                }
                ClipboardButton {
                    visible: bar.onBar("clipboard")
                    onClicked: bar.togglePopup(clipboard)
                }
                PassButton {
                    visible: bar.onBar("pass")
                    onClicked: bar.togglePopup(pass)
                }
                AlarmsButton {
                    visible: bar.onBar("alarms")
                    onClicked: bar.togglePopup(alarms)
                }
                NotificationButton {
                    visible: bar.onBar("notifications")
                    onClicked: bar.togglePopup(notificationCenter)
                }
                // The rest of the widgets, in a popup.
                IconButton {
                    visible: bar.drawerCount > 0
                    icon: Icons.drawer
                    onClicked: bar.togglePopup(drawer)
                }
            }

            Separator {
                vertical: !bar.vertical
                Layout.fillWidth: false
                Layout.fillHeight: false
                Layout.preferredWidth: bar.vertical ? bar.thickness / 2 : Look.borderWidth
                Layout.preferredHeight: bar.vertical ? Look.borderWidth : bar.thickness / 2
            }

            // Settings
            IconButton {
                icon: Icons.gear
                onClicked: bar.openSettings()
            }

            // A short divider between the two groups, across the bar
            Separator {
                vertical: !bar.vertical
                Layout.fillWidth: false
                Layout.fillHeight: false
                Layout.preferredWidth: bar.vertical ? bar.thickness / 2 : Look.borderWidth
                Layout.preferredHeight: bar.vertical ? Look.borderWidth : bar.thickness / 2
            }

            // Power
            FlexStack {
                vertical: bar.vertical
                gap: Look.gap.group

                IconButton {
                    icon: Icons.power
                    onClicked: bar.togglePopup(powerMenu)
                }
            }
        }
    }

    // Stuck: a border only on the side facing the windows.
    Rectangle {
        visible: !bar.floating
        color: Theme.activePalette.border
        width: bar.vertical ? Look.borderWidth : parent.width
        height: bar.vertical ? parent.height : Look.borderWidth
        x: bar.position === "left" ? parent.width - width : 0
        y: bar.position === "top" ? parent.height - height : 0
    }

    // Where each widget shows: on the bar, in the drawer, or (turned off
    // in Settings > Widgets) nowhere. A drawer widget that needs attention
    // (recording, an alarm ringing) comes out onto the bar until it's over.
    function shown(key) { return Settings.bar.widgets[key] && (key !== "pass" || Pass.available) }
    function needsAttention(key) {
        return key === "capture" ? Capture.recording : key === "alarms" ? Alarms.isRinging : false
    }
    function onBar(key) { return shown(key) && (!Settings.bar.drawer[key] || needsAttention(key)) }
    function inDrawer(key) { return shown(key) && !onBar(key) }
    readonly property int drawerCount:
        ["ai", "system", "network", "capture", "clipboard", "pass", "alarms", "notifications"]
            .filter(k => inDrawer(k)).length

    // Only one bar popup open at a time.
    function togglePopup(popup) {
        for (const p of [calendar, drawer, claude, system, network, capture, clipboard, pass, alarms, notificationCenter, powerMenu])
            if (p !== popup) p.visible = false
        popup.toggle()
    }

    // Popups anchor to the bar (not the button) and open on the side away
    // from its screen edge: the calendar centred along the bar, the power
    // menu lined up with its end, by the power button.
    Calendar {
        id: calendar
        anchorItem: barBox
        edge: bar.position
    }

    ClaudePopup {
        id: claude
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    SystemPopup {
        id: system
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    NetworkPopup {
        id: network
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    CapturePopup {
        id: capture
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    ClipboardPopup {
        id: clipboard
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    PassPopup {
        id: pass
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    AlarmPopup {
        id: alarms
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    NotificationCenter {
        id: notificationCenter
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }

    // The drawer: the widgets set to open from it (Settings > Widgets),
    // one row each, opening that widget's popup.
    BarPopup {
        id: drawer
        anchorItem: barBox
        edge: bar.position
        alignEnd: true

        // qs ipc -c vicshell call drawer toggle
        IpcHandler {
            target: "drawer"
            function toggle(): void { bar.togglePopup(drawer) }
        }

        FlexColumn {
            gap: Look.gap.list

            PickerRow {
                visible: bar.inDrawer("ai")
                onClicked: bar.togglePopup(claude)
                // The bar button itself, for its state; the row takes the click.
                ClaudeButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "AI"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("system")
                onClicked: bar.togglePopup(system)
                // The bar button itself, for its state; the row takes the click.
                SystemButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "System"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("network")
                onClicked: bar.togglePopup(network)
                // The bar button itself, for its state; the row takes the click.
                NetworkButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Network"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("capture")
                onClicked: bar.togglePopup(capture)
                // The bar button itself, for its state; the row takes the click.
                CaptureButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Screen capture"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("clipboard")
                onClicked: bar.togglePopup(clipboard)
                // The bar button itself, for its state; the row takes the click.
                ClipboardButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Clipboard"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("pass")
                onClicked: bar.togglePopup(pass)
                // The bar button itself, for its state; the row takes the click.
                PassButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Passwords"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("alarms")
                onClicked: bar.togglePopup(alarms)
                // The bar button itself, for its state; the row takes the click.
                AlarmsButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Alarms"; color: Theme.activePalette.popoverForeground }
            }
            PickerRow {
                visible: bar.inDrawer("notifications")
                onClicked: bar.togglePopup(notificationCenter)
                // The bar button itself, for its state; the row takes the click.
                NotificationButton { enabled: false; Layout.preferredWidth: Math.round(24 * Theme.textScale) }
                StyledText { Layout.fillWidth: true; text: "Notifications"; color: Theme.activePalette.popoverForeground }
            }
        }
    }

    PowerMenu {
        id: powerMenu
        anchorItem: barBox
        edge: bar.position
        alignEnd: true
    }
}
