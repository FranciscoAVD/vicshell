import QtQuick
import qs.config

// A small muted text link, underlined on hover, e.g. "Clear all" in a
// popup's header. Handle onClicked; Tab focuses it, Enter or Space clicks.
MouseArea {
    id: root

    property string text

    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor

    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            clicked(null)
            event.accepted = true
        }
    }
    FocusRing { cornerRadius: Look.radius.inline }

    StyledText {
        id: label
        size: "sm"
        font.underline: root.containsMouse || root.activeFocus
        color: Theme.activePalette.mutedForeground
        text: root.text
    }
}
