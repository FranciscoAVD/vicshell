import QtQuick
import QtQuick.Layouts
import qs.config

// Grid container. Children can use Layout.row / Layout.column /
// Layout.rowSpan / Layout.columnSpan to place themselves.
Item {
    id: root

    default property alias content: layout.data
    property alias columns: layout.columns
    property alias rows: layout.rows
    property real gap: Look.spacing.md
    property real rowGap: gap
    property real columnGap: gap
    property real padding: Look.spacing.none

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: layout.implicitHeight + padding * 2

    GridLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.padding
        rowSpacing: root.rowGap
        columnSpacing: root.columnGap
    }
}
