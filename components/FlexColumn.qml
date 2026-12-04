import QtQuick
import QtQuick.Layouts
import qs.config

// Vertical flex container. Children go into an inner ColumnLayout,
// so Layout.fillHeight / Layout.alignment work on them as usual.
Item {
    id: root

    default property alias content: layout.data
    property alias gap: layout.spacing
    property real padding: Look.spacing.none

    implicitWidth: layout.implicitWidth + padding * 2
    implicitHeight: layout.implicitHeight + padding * 2

    ColumnLayout {
        id: layout
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Look.spacing.md
    }
}
