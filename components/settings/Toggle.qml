import QtQuick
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

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.checked ? Theme.activePalette.primary : "transparent"
        border.width: Look.borderWidth
        // On: same colour as the fill; off: the palette's border colour
        border.color: root.checked ? Theme.activePalette.primary : Theme.activePalette.border
        Behavior on color { ColorAnimation { duration: 120 } }

        // Knob, inset by spacing.sm on every side (control-internal geometry)
        Rectangle {
            width: parent.height - Look.spacing.sm * 2
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - Look.spacing.sm : Look.spacing.sm
            color: root.checked ? Theme.activePalette.bg : Theme.activePalette.primary
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
