import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.components
import qs.config

// App launcher: a search box in the middle of the focused screen with the
// matching apps below (all apps A–Z before typing), as a list or a grid
// (Settings > Apps). Type to filter; arrows (or Ctrl+P / Ctrl+N) move,
// Enter launches, Esc or a click outside closes.
Scope {
    id: root

    property bool open: false

    // qs ipc -p /usr/local/share/vicshell call launcher <toggle|open>
    IpcHandler {
        target: "launcher"
        function toggle(): void { root.open = !root.open }
        function open(): void { root.open = true }
    }

    LazyLoader {
        active: root.open

        PanelWindow {
            id: window

            // The monitor with the focused workspace.
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "vicshell-launcher"
            color: "transparent"

            readonly property var results: Apps.search(search.text)

            function launch(entry) {
                if (!entry) return
                Apps.launch(entry)
                root.open = false
            }

            // Click outside the box: close
            MouseArea {
                anchors.fill: parent
                onClicked: root.open = false
            }

            Box {
                id: box
                // Top stays put as the results shrink.
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(parent.height * 0.25)
                width: Look.px(560)
                height: column.implicitHeight + padding * 2
                color: Theme.surface(Theme.activePalette.popover)
                border.width: Look.borderWidth
                border.color: Theme.activePalette.border

                // Swallow clicks on the box so they don't close it.
                MouseArea { anchors.fill: parent }

                FlexColumn {
                    id: column
                    width: parent.width
                    gap: Look.gap.group

                    FlexRow {
                        Layout.fillWidth: true
                        gap: Look.gap.icon

                        Icon {
                            icon: Icons.search
                            color: Theme.activePalette.mutedForeground
                        }
                        TextField {
                            id: search
                            Layout.fillWidth: true
                            fieldWidth: 0
                            placeholder: "Search apps"
                            onAccepted: window.launch(resultsView.current)
                            Component.onCompleted: focusInput()

                            Keys.onUpPressed: resultsView.moveRow(-1)
                            Keys.onDownPressed: resultsView.moveRow(1)
                            // In the grid, Left/Right move between results.
                            onKeyPressed: event => {
                                if (!resultsView.grid) return
                                if (event.key === Qt.Key_Left) { resultsView.move(-1); event.accepted = true }
                                else if (event.key === Qt.Key_Right) { resultsView.move(1); event.accepted = true }
                            }
                            Keys.onEscapePressed: root.open = false
                            Keys.onPressed: event => {
                                if (event.modifiers & Qt.ControlModifier) {
                                    if (event.key === Qt.Key_N) { resultsView.move(1); event.accepted = true }
                                    else if (event.key === Qt.Key_P) { resultsView.move(-1); event.accepted = true }
                                }
                            }
                        }
                    }

                    Separator {}

                    StyledText {
                        visible: window.results.length === 0
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.activePalette.mutedForeground
                        text: "No apps match"
                    }

                    LauncherResults {
                        id: resultsView
                        visible: window.results.length > 0
                        layout: Settings.launcher.apps
                        model: window.results
                        detailOf: entry => entry.genericName || entry.comment || ""
                        onChosen: entry => window.launch(entry)
                        // The app's icon, or a placeholder glyph.
                        icon: Component {
                            Item {
                                property var entry
                                property bool large
                                IconImage {
                                    id: appIcon
                                    anchors.fill: parent
                                    source: parent.entry?.icon ? Quickshell.iconPath(parent.entry.icon, true) : ""
                                    visible: status === Image.Ready
                                }
                                Icon {
                                    visible: !appIcon.visible
                                    anchors.centerIn: parent
                                    size: parent.large ? "2xl" : "base"
                                    icon: Icons.widgets
                                    color: Theme.activePalette.mutedForeground
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
