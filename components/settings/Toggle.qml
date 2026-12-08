import QtQuick
import qs.components
import qs.config

// On/off switch. Bind `checked` to a setting and write it back in onToggled.
MouseArea {
    id: root

    property bool checked: false
    signal toggled(bool checked)

    implicitWidth: 36
    implicitHeight: 20
    cursorShape: Qt.PointingHandCursor
    onClicked: toggled(!checked)
    // Keyboard: Tab focuses it, Enter or Space clicks it.
    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            clicked(null)
            event.accepted = true
        }
    }
    FocusRing { cornerRadius: root.height / 2; offset: Look.spacing.xs }

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.activePalette.primary : Theme.activePalette.input
        border.width: Look.borderWidth
        // Same colour as the track (shadcn switch: primary on, input off)
        border.color: color
        Behavior on color { ColorAnimation { duration: 120 } }

        // Knob, inset by spacing.sm on every side (control-internal geometry)
        Rectangle {
            width: parent.height - Look.spacing.sm * 2
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - Look.spacing.sm : Look.spacing.sm
            color: root.checked ? Theme.activePalette.primaryForeground : Theme.activePalette.foreground
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
