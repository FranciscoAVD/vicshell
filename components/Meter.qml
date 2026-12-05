import QtQuick
import QtQuick.Layouts
import qs.config

// A labelled gauge, filling its layout's width:
//   icon  Label ............ value
//         [=========-------------]
//         note (optional, muted)
FlexRow {
    id: meter

    property string icon
    property string label
    property string value
    property string note: ""
    property real fraction: 0
    // Past this the gauge turns red (see Gauge).
    property real warnAbove: 0.9

    Layout.fillWidth: true
    gap: Look.gap.icon

    Icon {
        Layout.alignment: Qt.AlignTop
        icon: meter.icon
        color: Theme.activePalette.mutedForeground
    }
    FlexColumn {
        Layout.fillWidth: true
        gap: Look.gap.label

        FlexRow {
            Layout.fillWidth: true
            StyledText { Layout.fillWidth: true; text: meter.label }
            StyledText {
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: meter.value
            }
        }
        Gauge {
            Layout.fillWidth: true
            fraction: meter.fraction
            warnAbove: meter.warnAbove
        }
        StyledText {
            visible: meter.note !== ""
            size: "sm"
            color: Theme.activePalette.mutedForeground
            text: meter.note
        }
    }
}
