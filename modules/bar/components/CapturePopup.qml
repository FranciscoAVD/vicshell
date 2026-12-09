import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.components
import qs.config

// Popup from the bar's capture button: take a screenshot (pick a region,
// window or screen, or the whole screen at once), start a recording, or
// stop the one running.
BarPopup {
    id: root

    readonly property real contentWidth: Look.px(260)
    property real now: Date.now()

    Timer {
        running: root.visible && Capture.recording
        repeat: true
        interval: 1000
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    // Close first, so the popup isn't in the shot.
    function run(action) {
        root.visible = false
        action()
    }

    component Action: PickerRow {
        id: action
        property string icon
        property string text
        property string hint
        Layout.preferredWidth: root.contentWidth

        Icon { icon: action.icon }
        StyledText { Layout.fillWidth: true; text: action.text }
        StyledText {
            visible: action.hint !== ""
            size: "sm"
            color: Theme.activePalette.mutedForeground
            text: action.hint
        }
    }

    FlexColumn {
        gap: Look.gap.group

        StyledText { font.bold: true; text: "Screen capture" }

        // While recording: time so far and Stop
        FlexRow {
            visible: Capture.recording
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.group

            Icon { icon: Icons.record; color: Theme.activePalette.destructive }
            StyledText {
                Layout.fillWidth: true
                text: `Recording · ${Capture.durationText(root.now - Capture.recordingSince)}`
            }
            Button {
                variant: "destructive"
                icon: Icons.stop
                text: "Stop"
                onClicked: Capture.stopRecording()
            }
        }

        FlexColumn {
            gap: Look.gap.list

            Action {
                icon: Icons.region
                text: "Screenshot"
                hint: "Super+S"
                onClicked: root.run(() => Capture.pick("screenshot"))
            }
            Action {
                icon: Icons.monitor
                text: "Full screen"
                hint: "Shift+Print"
                onClicked: root.run(() => Capture.screenshot(Hyprland.focusedMonitor?.name ?? null))
            }
            Action {
                visible: !Capture.recording
                icon: Icons.video
                text: "Record"
                hint: "Super+Print"
                onClicked: root.run(() => Capture.pick("record"))
            }
        }
    }
}
