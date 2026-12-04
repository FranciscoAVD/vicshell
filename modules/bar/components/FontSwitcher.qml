import QtQuick
import qs.components
import qs.config

// Font icon + active font name (rendered in that font); click to cycle.
MouseArea {
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    cursorShape: Qt.PointingHandCursor
    onClicked: Theme.cycleFont()

    FlexRow {
        id: row
        anchors.fill: parent
        gap: Look.iconSpacing

        Icon { icon: Icons.font }
        StyledText { text: Theme.activeFont }
    }
}
