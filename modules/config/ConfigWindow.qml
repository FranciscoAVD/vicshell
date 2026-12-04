import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Central settings window: a sidebar of sections and the active section's
// page. Pages only edit Settings; everything else follows via bindings.
//
// To add a section: add an entry to `sections` and a page in pages/.
FloatingWindow {
    id: root

    readonly property var sections: [
        { name: "Appearance", icon: Icons.palette, page: "pages/AppearancePage.qml" },
        { name: "Clock", icon: Icons.clock, page: "pages/ClockPage.qml" },
    ]
    property int currentSection: 0

    function toggle() {
        visible = !visible
    }

    // qs ipc -c vicshell call settings toggle
    IpcHandler {
        target: "settings"
        function toggle(): void { root.toggle() }
    }

    visible: false
    title: "vicshell settings"
    color: Theme.activePalette.bg
    implicitWidth: 828
    implicitHeight: 552

    Box {
        anchors.fill: parent
        padding: Look.spacing.xl
        radius: 0

        RowLayout {
            anchors.fill: parent
            spacing: Look.spacing.xl

            FlexColumn {
                Layout.alignment: Qt.AlignTop
                Layout.preferredWidth: 160
                gap: Look.spacing.xs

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
