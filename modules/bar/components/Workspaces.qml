import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.config

FlexRow {
    gap: Look.spacing.sm

    Repeater {
        model: Hyprland.workspaces

        delegate: Rectangle {
            required property var modelData

            implicitWidth: 22
            implicitHeight: 22
            color: "transparent"

            Icon {
                anchors.centerIn: parent
                icon: modelData.active ? Icons.dot : Icons.dotOutline
                color: modelData.active ? Theme.activePalette.primary : Theme.activePalette.accent
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: modelData.activate()
            }
        }
    }
}
