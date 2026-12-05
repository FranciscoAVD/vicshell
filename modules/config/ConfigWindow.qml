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
            color: Theme.activePalette.bg
            implicitWidth: 828
            implicitHeight: 552

            // No outer padding: the sidebar and the page each have their own
            // margins, so the separator between them runs the full window height.
            Box {
                anchors.fill: parent
                padding: Look.spacing.none
                radius: 0

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    FlexColumn {
                        Layout.alignment: Qt.AlignTop
                        Layout.preferredWidth: 160
                        Layout.margins: Look.padding.surface
                        gap: Look.gap.list

                        Repeater {
                            model: root.sections

                            delegate: PickerRow {
                                required property var modelData
                                required property int index

                                active: index === root.currentSection
                                onClicked: root.currentSection = index

                                Icon { icon: modelData.icon }
                                StyledText { text: modelData.name }
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillHeight: true
                        implicitWidth: 1
                        color: Theme.activePalette.primary
                        opacity: 0.4
                    }

                    StackLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.margins: Look.padding.surface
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
