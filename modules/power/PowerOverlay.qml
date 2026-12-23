import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config

// The power menu, from the bar's power button: covers every screen, dimmed,
// with lock, log out, restart and shut down in the middle of the focused
// one. An action runs as soon as it's chosen; opening the menu is the
// confirmation step. Arrows or Tab move, Enter chooses, Esc or a click
// outside closes. Opened by Ui.powerMenuOpen.
Scope {
    id: root

    // How far the screen fades into the background colour, 0–1.
    readonly property real dim: 0.85

    // The screen with the options: the focused one when the menu opened.
    property string screenName: ""

    readonly property var actions: [
        // The lock screen (modules/lock), like Super+L.
        { label: "Lock", icon: Icons.lock, lock: true },
        // Same as the SUPER + M bind in ~/.config/hypr/conf/keybinds.lua
        { label: "Log out", icon: Icons.logout,
          command: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { label: "Restart", icon: Icons.restart, command: ["systemctl", "reboot"] },
        { label: "Shut down", icon: Icons.power, command: ["systemctl", "poweroff"], destructive: true },
    ]

    function run(action) {
        Ui.powerMenuOpen = false
        if (action.lock) Ui.locked = true
        else Quickshell.execDetached(action.command)
    }

    // qs ipc -p /usr/local/share/vicshell call power <toggle|open>
    IpcHandler {
        target: "power"
        function toggle(): void { Ui.powerMenuOpen = !Ui.powerMenuOpen }
        function open(): void { Ui.powerMenuOpen = true }
    }

    Connections {
        target: Ui
        function onPowerMenuOpenChanged() {
            if (!Ui.powerMenuOpen) {
                windows.model = []
                return
            }
            const focused = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            root.screenName = focused?.name ?? ""
            windows.model = Quickshell.screens
        }
    }

    Variants {
        id: windows
        model: []

        PanelWindow {
            id: window

            required property var modelData
            readonly property bool main: modelData.name === root.screenName

            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "vicshell-power"
            color: "transparent"

            Rectangle {
                anchors.fill: parent
                color: Theme.activePalette.background
                opacity: root.dim
            }

            // Click outside the options: close
            MouseArea {
                anchors.fill: parent
                onClicked: Ui.powerMenuOpen = false
            }

            FlexRow {
                id: row
                visible: window.main
                anchors.centerIn: parent
                gap: Look.gap.section

                function move(step) {
                    const n = options.count
                    let at = 0
                    for (let i = 0; i < n; i++) if (options.itemAt(i).activeFocus) at = i
                    options.itemAt((at + step + n) % n).forceActiveFocus()
                }

                Keys.onEscapePressed: Ui.powerMenuOpen = false
                Keys.onLeftPressed: move(-1)
                Keys.onRightPressed: move(1)

                Repeater {
                    id: options
                    model: root.actions

                    delegate: MouseArea {
                        id: option
                        required property var modelData
                        required property int index

                        readonly property color textColor: modelData.destructive
                            ? Theme.activePalette.destructive
                            : Theme.activePalette.popoverForeground

                        implicitWidth: Look.px(144)
                        implicitHeight: Look.px(144)
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.run(modelData)

                        // Starts on Lock, the harmless one.
                        Component.onCompleted: if (index === 0 && window.main) forceActiveFocus()

                        activeFocusOnTab: true
                        Keys.onPressed: event => {
                            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                                clicked(null)
                                event.accepted = true
                            }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: Look.radius.surface
                            color: option.containsMouse ? Theme.activePalette.accent : Theme.activePalette.popover
                            border.width: Look.borderWidth
                            border.color: Theme.activePalette.border
                        }
                        FocusRing { cornerRadius: Look.radius.surface }

                        FlexColumn {
                            anchors.centerIn: parent
                            gap: Look.gap.group

                            Icon {
                                Layout.alignment: Qt.AlignHCenter
                                icon: option.modelData.icon
                                size: "2xl"
                                color: option.textColor
                            }
                            StyledText {
                                Layout.alignment: Qt.AlignHCenter
                                text: option.modelData.label
                                color: option.textColor
                            }
                        }
                    }
                }
            }
        }
    }
}
