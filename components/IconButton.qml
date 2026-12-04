import QtQuick
import qs.config

// Clickable Icon. Same props as Icon (icon, size, color); handle onClicked.
MouseArea {
    property alias icon: glyph.icon
    property alias size: glyph.size
    property alias color: glyph.color

    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight
    cursorShape: Qt.PointingHandCursor

    Icon {
        id: glyph
        anchors.centerIn: parent
    }
}
