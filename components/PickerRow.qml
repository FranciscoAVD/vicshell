import QtQuick
import QtQuick.Layouts
import qs.config

// Selectable row for pickers: children are laid out in a FlexRow, the row
// highlights on hover, and `active` marks the current choice. Handle onClicked.
// Colours follow shadcn: `highlight` (accent) behind hovered/active rows,
// `outline` (ring) around the active one. The settings sidebar passes its
// sidebar-accent / sidebar-ring.
MouseArea {
    id: root

    default property alias content: row.content
    property bool active: false
    property color highlight: Theme.activePalette.accent
    property color outline: Theme.activePalette.ring

    Layout.fillWidth: true
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Rectangle {
        anchors.fill: parent
        radius: Look.controlRadius
        color: root.highlight
        visible: root.active || root.containsMouse
    }
    Rectangle {
        anchors.fill: parent
        radius: Look.controlRadius
        color: "transparent"
        border.width: Look.borderWidthThin
        border.color: root.outline
        visible: root.active
    }

    FlexRow {
        id: row
        anchors.fill: parent
        padding: Look.padding.control
        gap: Look.gap.icon
    }
}
