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
// matching apps below (all apps A–Z before typing). Type to filter;
// Up/Down (or Ctrl+P / Ctrl+N) move, Enter launches, Esc or a click
// outside closes.
Scope {
    id: root

    property bool open: false

    // qs ipc -c vicshell call launcher <toggle|open>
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
            function move(step) {
                list.currentIndex = Math.max(0, Math.min(results.length - 1, list.currentIndex + step))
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
                            onTextChanged: list.currentIndex = 0
                            onAccepted: window.launch(window.results[list.currentIndex])
                            Component.onCompleted: focusInput()

                            Keys.onUpPressed: window.move(-1)
                            Keys.onDownPressed: window.move(1)
                            Keys.onEscapePressed: root.open = false
                            Keys.onPressed: event => {
                                if (event.modifiers & Qt.ControlModifier) {
                                    if (event.key === Qt.Key_N) { window.move(1); event.accepted = true }
                                    else if (event.key === Qt.Key_P) { window.move(-1); event.accepted = true }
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

                    ListView {
                        id: list
                        visible: window.results.length > 0
                        Layout.fillWidth: true
                        // Up to 8 rows, then scroll
                        Layout.preferredHeight: Math.min(contentHeight, 8 * (rowHeight + spacing) - spacing)
                        readonly property real rowHeight: Look.px(32) + Look.padding.control * 2
                        clip: true
                        spacing: Look.gap.list
                        boundsBehavior: Flickable.StopAtBounds
                        highlightMoveDuration: 0
                        model: window.results

                        delegate: PickerRow {
                            id: row
                            required property var modelData
                            required property int index
                            width: ListView.view.width
                            // Arrows drive the list from the search field.
                            activeFocusOnTab: false
                            active: index === list.currentIndex
                            onContainsMouseChanged: if (containsMouse) list.currentIndex = index
                            onClicked: window.launch(modelData)

                            IconImage {
                                id: appIcon
                                implicitSize: Look.px(32)
                                source: row.modelData.icon ? Quickshell.iconPath(row.modelData.icon, true) : ""
                                visible: status === Image.Ready
                            }
                            // No icon: a placeholder glyph in the same space
                            Icon {
                                visible: !appIcon.visible
                                Layout.preferredWidth: Look.px(32)
                                horizontalAlignment: Text.AlignHCenter
                                icon: Icons.widgets
                                color: Theme.activePalette.mutedForeground
                            }
                            FlexColumn {
                                Layout.fillWidth: true
                                gap: 0
                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    text: row.modelData.name
                                }
                                StyledText {
                                    readonly property string detail: row.modelData.genericName || row.modelData.comment
                                    visible: detail !== ""
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    size: "sm"
                                    color: Theme.activePalette.mutedForeground
                                    text: detail
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
