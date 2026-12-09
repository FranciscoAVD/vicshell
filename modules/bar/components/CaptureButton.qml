import QtQuick
import qs.components
import qs.config

// Bar button for screen capture: a camera, or while recording a red record
// glyph with the time so far.
IconButton {
    id: root

    // Ticks the elapsed time while recording.
    property real now: Date.now()
    Timer {
        running: Capture.recording
        repeat: true
        interval: 1000
        triggeredOnStart: true
        onTriggered: root.now = Date.now()
    }

    icon: Capture.recording ? Icons.record : Icons.camera
    color: Capture.recording ? Theme.activePalette.destructive : Theme.activePalette.foreground

    StyledText {
        visible: Capture.recording
        anchors.left: parent.right
        anchors.leftMargin: Look.spacing.xs
        anchors.verticalCenter: parent.verticalCenter
        size: "sm"
        color: Theme.activePalette.destructive
        text: Capture.durationText(root.now - Capture.recordingSince)
    }
}
