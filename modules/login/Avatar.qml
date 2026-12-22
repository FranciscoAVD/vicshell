import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// A user as the login and lock screens show them: a round avatar with their
// initials over their name. `selected` fills it with the primary colour;
// `hovered` (e.g. from a MouseArea around it) lights the ring.
FlexColumn {
    id: root

    property string name: ""
    property bool selected: true
    property bool hovered: false

    gap: Look.gap.items

    function initials(name) {
        const words = name.trim().split(/\s+/)
        return (words.length > 1 ? words[0][0] + words[words.length - 1][0] : name.slice(0, 2)).toUpperCase()
    }

    Rectangle {
        Layout.alignment: Qt.AlignHCenter
        width: Look.px(72)
        height: width
        radius: width / 2
        color: root.selected ? Theme.activePalette.primary : Theme.activePalette.muted
        border.width: Look.borderWidth
        border.color: root.selected || root.hovered ? Theme.activePalette.ring : Theme.activePalette.border
        opacity: root.selected || root.hovered ? 1 : 0.7

        StyledText {
            anchors.centerIn: parent
            size: "xl"
            font.bold: true
            color: root.selected ? Theme.activePalette.primaryForeground : Theme.activePalette.mutedForeground
            text: root.initials(root.name)
        }
    }
    StyledText {
        Layout.alignment: Qt.AlignHCenter
        font.bold: root.selected
        color: root.selected ? Theme.activePalette.foreground : Theme.activePalette.mutedForeground
        text: root.name
    }
}
