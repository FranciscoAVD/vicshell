import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.bar

// Widget launcher (Super+W, or the bar's widgets button): like the app
// launcher, but for the bar's widgets. A
// search box in the middle of the focused screen with the widgets in
// BarWidgets that are turned on, whether on the bar or in the drawer.
// Type to filter; Up/Down (or Ctrl+P / Ctrl+N) move, Enter opens the
// widget's popup by the bar, Esc or a click outside closes.
Scope {
    id: root

    // qs ipc -c vicshell call widgets <toggle|open|popup KEY>
    IpcHandler {
        target: "widgets"
        function toggle(): void { Ui.widgetLauncherOpen = !Ui.widgetLauncherOpen }
        function open(): void { Ui.widgetLauncherOpen = true }
        // Open a widget's popup directly, by its key in BarWidgets.
        function popup(key: string): void { Ui.openWidget(key) }
    }

    // The widgets turned on (with something to show), matching the search.
    function search(text) {
        const q = text.trim().toLowerCase()
        return BarWidgets.all.filter(w => BarWidgets.shown(w)
            && (q === "" || w.name.toLowerCase().includes(q) || w.detail.toLowerCase().includes(q)))
    }

    LazyLoader {
        active: Ui.widgetLauncherOpen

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

            readonly property var results: root.search(search.text)

            // Close first, so the popup gets the keyboard once this has let go.
            function choose(widget) {
                if (!widget) return
                Ui.widgetLauncherOpen = false
                Qt.callLater(() => Ui.openWidget(widget.key))
            }
            function move(step) {
                list.currentIndex = Math.max(0, Math.min(results.length - 1, list.currentIndex + step))
            }

            // Click outside the box: close
            MouseArea {
                anchors.fill: parent
                onClicked: Ui.widgetLauncherOpen = false
            }

            Box {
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
                            placeholder: "Search widgets"
                            onTextChanged: list.currentIndex = 0
                            onAccepted: window.choose(window.results[list.currentIndex])
                            Component.onCompleted: focusInput()

                            Keys.onUpPressed: window.move(-1)
                            Keys.onDownPressed: window.move(1)
                            Keys.onEscapePressed: Ui.widgetLauncherOpen = false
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
                        text: "No widgets match"
                    }

                    ListView {
                        id: list
                        visible: window.results.length > 0
                        Layout.fillWidth: true
                        Layout.preferredHeight: contentHeight
                        spacing: Look.gap.list
                        interactive: false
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
                            onClicked: window.choose(modelData)

                            // The bar button, for its state; the row takes the click.
                            Loader {
                                Layout.preferredWidth: Look.px(32)
                                sourceComponent: row.modelData.button
                                onLoaded: item.enabled = false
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
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    size: "sm"
                                    color: Theme.activePalette.mutedForeground
                                    text: row.modelData.detail
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
