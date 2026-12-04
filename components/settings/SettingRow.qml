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
    default property alias control: slot.content

    Layout.fillWidth: true
    gap: Look.spacing.xl

    FlexColumn {
        Layout.fillWidth: true
        gap: Look.spacing.xs

        StyledText { text: root.label }
        StyledText {
            visible: root.description !== ""
            text: root.description
            size: "sm"
            opacity: 0.6
        }
    }

    FlexRow {
        id: slot
        Layout.alignment: Qt.AlignVCenter
    }
}
