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
        { name: "Apps", icon: Icons.terminal, page: "pages/AppsPage.qml" },
        { name: "Bar", icon: Icons.bar, page: "pages/BarPage.qml" },
        { name: "Date & Time", icon: Icons.clock, page: "pages/ClockPage.qml" },
        { name: "Lock", icon: Icons.lock, page: "pages/LockPage.qml" },
        { name: "Notifications", icon: Icons.bell, page: "pages/NotificationsPage.qml" },
        { name: "Widgets", icon: Icons.widgets, page: "pages/WidgetsPage.qml" },
    ]
    // Kept outside the window so the last section survives close/reopen.
    property int currentSection: 0

    function toggle() {
        loader.active = !loader.active
    }

    // qs ipc -p /usr/local/share/vicshell call settings toggle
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
            // The Box below paints the sidebar colour, at the background opacity.
            color: "transparent"
            id: window
            // Grows with the text size setting.
            implicitWidth: Math.round(828 * Theme.textScale)
            implicitHeight: Math.round(552 * Theme.textScale)

            // Hyprland sizes a floating window once, when it opens, and
            // ignores the size it asks for later; so when the text size
            // changes while open, resize (and re-centre) it through Hyprland.
            Connections {
                target: Theme
                function onTextScaleChanged() { resize.running = true }
            }
            Process {
                id: resize
                readonly property string target: `window = 'title:^${window.title}$'`
                command: ["hyprctl", "eval",
                    `hl.dispatch(hl.dsp.window.resize({ x = ${window.implicitWidth}, y = ${window.implicitHeight}, ${target} }));`
                    + ` hl.dispatch(hl.dsp.window.center({ ${target} }))`]
            }

            // The window is the sidebar's colour; the settings pages sit on
            // their own bordered pane, inset from the window's edges.
            Box {
                anchors.fill: parent
                padding: Look.spacing.none
                radius: 0
                color: Theme.surface(Theme.activePalette.sidebar)

                RowLayout {
                    anchors.fill: parent
                    spacing: 0

                    // Sidebar: on the window's sidebar colour, full height,
                    // as wide as its longest section name needs (so it grows
                    // with the text size), plus room to breathe.
                    Item {
                        Layout.fillHeight: true
                        Layout.preferredWidth: sectionList.implicitWidth + Look.padding.list * 2 + Look.padding.surface * 2

                        FlexColumn {
                            id: sectionList
                            anchors.top: parent.top
                            anchors.left: parent.left
                            anchors.right: parent.right
                            // The first row's label lines up with the page's
                            // first heading: the pane's gap and padding above
                            // the page, less the row's own padding.
                            anchors.topMargin: Look.padding.list + Look.padding.surface - Look.padding.control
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

                                    // Icons from different sets differ in width: a
                                    // fixed cell with the glyph centred keeps every
                                    // name starting at the same place.
                                    Icon {
                                        Layout.preferredWidth: Math.round(fontInfo.pixelSize * 1.5)
                                        horizontalAlignment: Text.AlignHCenter
                                        icon: modelData.icon
                                        color: Theme.activePalette.sidebarForeground
                                    }
                                    StyledText {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignLeft
                                        text: modelData.name
                                        color: Theme.activePalette.sidebarForeground
                                    }
                                }
                            }
                        }
                    }

                    // Settings pane: background colour, border and rounded
                    // corners, inset from the window's top, right and bottom
                    // edges. On the left, the sidebar's side padding plus
                    // this margin make a gap.group between rows and pane.
                    Box {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        color: Theme.surface(Theme.activePalette.background)
                        Layout.leftMargin: Look.gap.group - Look.padding.list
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
