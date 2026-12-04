import QtQuick
import qs.components
import qs.config

// Palette icon + active palette name; click to cycle.
MouseArea {
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    cursorShape: Qt.PointingHandCursor
    onClicked: Theme.cyclePalette()

    FlexRow {
        id: row
        anchors.fill: parent
        gap: Look.iconSpacing

        Icon { icon: Icons.palette }
        StyledText { text: Theme.activePalette.name }
    }
}
