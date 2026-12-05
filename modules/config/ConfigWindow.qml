import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
// Unused here, but pages are loaded by URL (see Loader below), so Quickshell
// only registers modules they import if a statically-reached file imports them too.
import qs.components.settings
import qs.config

// Central settings window: a sidebar of sections and the active section's
// page. Pages only edit Settings; everything else follows via bindings.
//
// To add a section: add an entry to `sections` and a page in pages/.
//
// The window is created on open and destroyed on close. A FloatingWindow
// closed by the compositor (e.g. Hyprland's close bind) emits `closed` and
// can't be shown again, so each open gets a fresh one instead.
Scope {
    id: root

    readonly property var sections: [
        { name: "Appearance", icon: Icons.palette, page: "pages/AppearancePage.qml" },
        { name: "Date & Time", icon: Icons.clock, page: "pages/ClockPage.qml" },
    ]
    // Kept outside the window so the last section survives close/reopen.
    property int currentSection: 0

    function toggle() {
        loader.active = !loader.active
    }

    // qs ipc -c vicshell call settings toggle
    IpcHandler {
        target: "settings"
        function toggle(): void { root.toggle() }
    }

    LazyLoader {
        id: loader
        active: false

        FloatingWindow {
            visible: true
            onClosed: loader.active = false
            title: "vicshell settings"
            color: Theme.activePalette.sidebar
            implicitWidth: 828
            implicitHeight: 552

            // The window is the sidebar's colour; the settings pages sit on
            // their own bordered pane, inset from the window's edges.
            Box {
                anchors.fill: parent
                padding: Look.spacing.none
                radius: 0
                color: Theme.activePalette.sidebar

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    // Sidebar: on the window's sidebar colour, full height.
                    Item {
                        Layout.fillHeight: true
                        Layout.preferredWidth: 160 + Look.padding.surface * 2

                        FlexColumn {
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            // A list of rows: the pane's padding on top, the
                            // tighter list inset at the sides.
                            anchors.topMargin: Look.padding.surface
                            anchors.leftMargin: Look.padding.list
                            anchors.rightMargin: Look.padding.list
                            gap: Look.gap.list

                            Repeater {
                                model: root.sections

                                delegate: PickerRow {
                                    required property var modelData
                                    required property int index

                                    active: index === root.currentSection
                                    highlight: Theme.activePalette.sidebarAccent
                                    outline: Theme.activePalette.sidebarRing
                                    onClicked: root.currentSection = index

                                    Icon { icon: modelData.icon; color: Theme.activePalette.sidebarForeground }
                                    StyledText { text: modelData.name; color: Theme.activePalette.sidebarForeground }
                                }
                            }
                        }
                    }

                    // Settings pane: background colour, border and rounded
                    // corners, inset from the window's top, right and bottom
                    // edges (the sidebar's own side padding spaces its left).
                    Box {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.topMargin: Look.padding.list
                        Layout.rightMargin: Look.padding.list
                        Layout.bottomMargin: Look.padding.list
                        border.width: Look.borderWidth
                        border.color: Theme.activePalette.border

                        StackLayout {
                            anchors.fill: parent
                            currentIndex: root.currentSection

                            Repeater {
                                model: root.sections

                                delegate: Flickable {
                                    required property var modelData

                                    clip: true
                                    contentHeight: page.implicitHeight
                                    boundsBehavior: Flickable.StopAtBounds

                                    Loader {
                                        id: page
                                        width: parent.width
                                        source: Qt.resolvedUrl(modelData.page)
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
