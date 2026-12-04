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
        border.color: Theme.activePalette.primary
        Behavior on color { ColorAnimation { duration: 120 } }

        Rectangle {
            width: parent.height - 8
            height: width
            radius: width / 2
            anchors.verticalCenter: parent.verticalCenter
            x: root.checked ? parent.width - width - 4 : 4
            color: root.checked ? Theme.activePalette.bg : Theme.activePalette.primary
            Behavior on x { NumberAnimation { duration: 120; easing.type: Easing.OutQuad } }
        }
    }
}
