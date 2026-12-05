import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.config

// Workspace dots; a row, or a column on a vertical bar.
FlexStack {
    gap: Look.gap.list

    Repeater {
        model: Hyprland.workspaces

        delegate: Rectangle {
            required property var modelData

            implicitWidth: Look.px(22)
            implicitHeight: Look.px(22)
            color: "transparent"

            Icon {
                anchors.centerIn: parent
                icon: modelData.active ? Icons.dot : Icons.dotOutline
                color: modelData.active ? Theme.activePalette.primary : Theme.activePalette.secondary
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.activate()
            }
        }
    }
}
