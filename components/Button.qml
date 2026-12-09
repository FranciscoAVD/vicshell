import QtQuick
import qs.config

// Text button, shadcn-style variants:
//   primary      filled with the primary colour
//   outline      bordered, accent background on hover (default)
//   ghost        no border, accent background on hover
//   destructive  destructive-coloured text, accent background on hover
// Optional leading icon. Handle onClicked.
MouseArea {
    id: root

    property string text
    property string icon: ""
    property string variant: "outline"
    property string size: "base"

    readonly property color foreground:
        !enabled ? Theme.activePalette.mutedForeground
        : variant === "primary" ? Theme.activePalette.primaryForeground
        : variant === "destructive" ? Theme.activePalette.destructive
        : Theme.activePalette.foreground

    implicitWidth: row.implicitWidth + Look.padding.control * 2
    implicitHeight: row.implicitHeight + Look.padding.control
    hoverEnabled: true
    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
    opacity: enabled ? 1 : 0.6
    // Keyboard: Tab focuses it, Enter or Space clicks it.
    activeFocusOnTab: enabled
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
            clicked(null)
            event.accepted = true
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Look.radius.control
        color: root.variant === "primary"
            ? (root.containsMouse && root.enabled ? Qt.darker(Theme.activePalette.primary, 1.1) : Theme.activePalette.primary)
            : (root.containsMouse && root.enabled ? Theme.activePalette.accent : "transparent")
        border.width: root.variant === "outline" ? Look.borderWidth : 0
        border.color: Theme.activePalette.input
    }
    FocusRing { offset: root.variant === "primary" ? Look.spacing.xs : 0 }

    FlexRow {
        id: row
        anchors.centerIn: parent
        gap: Look.gap.icon

        Icon {
            visible: root.icon !== ""
            icon: root.icon
            size: root.size
            color: root.foreground
        }
        StyledText {
            visible: root.text !== ""
            size: root.size
            color: root.foreground
            text: root.text
        }
    }
}
