import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// Standard settings row: label (+ optional description) on the left, the
// control (this item's children) on the right.
FlexRow {
    id: root

    property string label
    property string description
    property color descriptionColor: Theme.activePalette.mutedForeground
    default property alias control: slot.content

    Layout.fillWidth: true
    gap: Look.gap.group

    FlexColumn {
        Layout.fillWidth: true
        gap: Look.gap.label

        StyledText { text: root.label }
        StyledText {
            visible: root.description !== ""
            text: root.description
            size: "sm"
            color: root.descriptionColor
        }
    }

    FlexRow {
        id: slot
        Layout.alignment: Qt.AlignVCenter
    }
}
