import QtQuick
import qs.config

// Clickable Icon. Same props as Icon (icon, size, color); handle onClicked.
MouseArea {
    id: root
    property alias icon: glyph.icon
    property alias size: glyph.size
    property alias color: glyph.color

    implicitWidth: glyph.implicitWidth
    implicitHeight: glyph.implicitHeight
    cursorShape: Qt.PointingHandCursor
    // Keyboard: Tab focuses it, Enter or Space clicks it.
    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            clicked(null)
            event.accepted = true
        }
    }
    FocusRing { cornerRadius: Look.radius.inline }

    Icon {
        id: glyph
        anchors.centerIn: parent
    }
}
