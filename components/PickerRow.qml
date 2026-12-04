import QtQuick
import QtQuick.Layouts
import qs.config

// Selectable row for pickers: children are laid out in a FlexRow, the row
// highlights on hover, and `active` marks the current choice. Handle onClicked.
MouseArea {
    id: root

    default property alias content: row.content
    property bool active: false

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: Look.borderRadius / 2
        color: Theme.activePalette.primary
        opacity: root.active ? 0.3 : root.containsMouse ? 0.12 : 0
    }
    Rectangle {
        anchors.fill: parent
        radius: Look.borderRadius / 2
        color: "transparent"
        border.width: 1
        border.color: Theme.activePalette.primary
        visible: root.active
    }

    FlexRow {
        id: row
        anchors.fill: parent
        padding: Look.spacing.sm
        gap: Look.iconSpacing
    }
}
