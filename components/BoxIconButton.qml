import QtQuick
import qs.config

// IconButton with a larger hit area: the icon sits centred in a square Box
// (control padding), the whole box is clickable and highlights on hover.
// Same props as Icon (icon, size, color); handle onClicked.
MouseArea {
    id: root

    property alias icon: glyph.icon
    property alias size: glyph.size
    property alias color: glyph.color
    // Space around the icon, inside the hover box.
    property real padding: Look.padding.control

    implicitWidth: box.implicitWidth
    implicitHeight: box.implicitHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    Box {
        id: box
        anchors.fill: parent
        padding: root.padding
        radius: Look.radius.control
        color: root.containsMouse ? Theme.activePalette.accent : "transparent"
        // Square, sized by the icon's larger side
        implicitWidth: Math.max(glyph.implicitWidth, glyph.implicitHeight) + padding * 2
        implicitHeight: implicitWidth

        Icon {
            id: glyph
            anchors.centerIn: parent
        }
    }

    // Keyboard: Tab focuses it, Enter or Space clicks it.
    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            clicked(null)
            event.accepted = true
        }
    }
    FocusRing {}
}
