import QtQuick
import qs.config

// A thin track filled to `fraction` (0..1), in the first chart colour (it's
// data, not a control) and red past `warnAbove` (90 %; 1 or more never warns). Horizontal by default;
// vertical fills from the bottom.
Rectangle {
    id: track

    property real fraction: 0
    property bool vertical: false
    property real warnAbove: 0.9
    property color fill: Theme.activePalette.chart1

    implicitHeight: vertical ? 32 : 4
    implicitWidth: vertical ? 6 : 100
    radius: Math.min(width, height) / 2
    color: Theme.activePalette.muted

    Rectangle {
        readonly property real f: Math.max(0, Math.min(1, track.fraction))
        anchors.left: parent.left
        anchors.bottom: parent.bottom
        width: track.vertical ? parent.width : parent.width * f
        height: track.vertical ? parent.height * f : parent.height
        radius: track.radius
        color: f > track.warnAbove ? Theme.activePalette.destructive : track.fill
        Behavior on width { NumberAnimation { duration: 300 } }
        Behavior on height { NumberAnimation { duration: 300 } }
    }
}
