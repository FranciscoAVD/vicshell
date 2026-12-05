import QtQuick
import QtQuick.Shapes
import qs.config

// A circular progress ring: a muted track with an arc for `progress`
// (0..1), drawn clockwise from the top. Children are centred inside it.
Item {
    id: root

    property real progress: 0
    property real thickness: 4
    property color color: Theme.activePalette.primary
    property color trackColor: Theme.activePalette.muted
    default property alias content: inner.data

    implicitWidth: Look.px(48)
    implicitHeight: Look.px(48)

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            fillColor: "transparent"
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2
                radiusY: (root.height - root.thickness) / 2
                startAngle: 0
                sweepAngle: 360
            }
        }
        ShapePath {
            strokeColor: root.color
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2
                radiusY: (root.height - root.thickness) / 2
                startAngle: -90
                sweepAngle: 360 * Math.max(0, Math.min(1, root.progress))
            }
        }
    }

    Item {
        id: inner
        anchors.centerIn: parent
        width: childrenRect.width
        height: childrenRect.height
    }
}
