import QtQuick
import qs.config

// Styled surface (the QML equivalent of a styled div): themed background,
// radius and padding. Put a FlexRow/FlexColumn inside for layout.
Rectangle {
    id: root

    default property alias content: inner.data
    property real padding: Look.padding.surface

    color: Theme.activePalette.background
    radius: Look.radius.surface

    // Natural size = largest child's natural size + padding. Uses implicit
    // sizes rather than childrenRect, so anchored children don't cause loops.
    implicitWidth: maxOf("implicitWidth") + padding * 2
    implicitHeight: maxOf("implicitHeight") + padding * 2

    function maxOf(prop) {
        let m = 0
        for (const c of inner.children) m = Math.max(m, c[prop])
        return m
    }

    Item {
        id: inner
        anchors.fill: parent
        anchors.margins: root.padding
    }
}
