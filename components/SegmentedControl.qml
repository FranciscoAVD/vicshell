import QtQuick
import QtQuick.Layouts
import qs.config

// A row of mutually exclusive segments on a muted track; the selected one
// is raised. Fills its layout's width with equal segments. Keyboard: Tab
// focuses it, Left / Right pick the neighbouring segment.
//
//   SegmentedControl {
//       model: ["Alarms", "Timer"]
//       currentIndex: page
//       onActivated: index => page = index
//   }
Rectangle {
    id: root

    property var model: []
    property int currentIndex: 0
    signal activated(int index)

    Layout.fillWidth: true
    implicitHeight: segments.implicitHeight + Look.spacing.xs * 2
    radius: Look.radius.control
    color: Theme.activePalette.muted

    activeFocusOnTab: true
    Keys.onLeftPressed: if (currentIndex > 0) activated(currentIndex - 1)
    Keys.onRightPressed: if (currentIndex < model.length - 1) activated(currentIndex + 1)
    FocusRing {}

    RowLayout {
        id: segments
        anchors.fill: parent
        anchors.margins: Look.spacing.xs
        spacing: Look.spacing.xs

        Repeater {
            model: root.model

            MouseArea {
                id: segment
                required property string modelData
                required property int index
                readonly property bool selected: index === root.currentIndex

                Layout.fillWidth: true
                Layout.preferredWidth: 1
                implicitHeight: label.implicitHeight + Look.spacing.sm * 2
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.activated(index)

                Rectangle {
                    anchors.fill: parent
                    radius: Math.max(0, Look.radius.control - Look.spacing.xs / 2)
                    color: segment.selected ? Theme.activePalette.popover : "transparent"
                    border.width: segment.selected ? Look.borderWidth : 0
                    border.color: Theme.activePalette.border
                }
                StyledText {
                    id: label
                    anchors.centerIn: parent
                    size: "sm"
                    font.bold: segment.selected
                    color: segment.selected || segment.containsMouse
                        ? Theme.activePalette.foreground : Theme.activePalette.mutedForeground
                    text: segment.modelData
                }
            }
        }
    }
}
