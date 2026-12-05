import QtQuick
import QtQuick.Layouts
import qs.config

// Flex container that lays its children out in a row, or in a column when
// `vertical` is true. Used by the bar so its groups follow its orientation.
// Same API as FlexRow / FlexColumn. Children are centred across the line
// (horizontally in a column, vertically in a row), so narrower items line
// up on the bar's centre.
Item {
    id: root

    default property alias content: layout.data
    property bool vertical: false
    property real gap: Look.gap.items
    property real padding: Look.spacing.none
    // Applied to every child; centred by default.
    property int childAlignment: Qt.AlignCenter

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: layout.implicitHeight + padding * 2

    // One line: rows/columns stay unlimited, so flow decides the direction.
    GridLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.padding
        flow: root.vertical ? GridLayout.TopToBottom : GridLayout.LeftToRight
        rowSpacing: root.gap
        columnSpacing: root.gap

        // Also catches children added later (e.g. by a Repeater).
        onChildrenChanged: root.align()
    }

    onChildAlignmentChanged: align()
    function align() {
        for (const child of layout.children)
            child.Layout.alignment = childAlignment
    }
}
