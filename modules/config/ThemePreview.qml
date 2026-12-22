import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.components
import qs.config

// A palette shown on its wallpaper without applying it: a miniature bar and
// popup (title, text, a focused field, a toggle, a meter, buttons, the chart
// colours) drawn in `colors` over the wallpaper, full width at
// 16:9. Everything here is plain shapes coloured from `colors` only, so the
// rest of the shell keeps the theme in use. `colors` is a resolved palette
// (Theme.resolve); `source` the wallpaper's file URL, or empty for none.
ClippingRectangle {
    id: root

    required property var colors
    property string source

    // Sizes of the miniature, at the shell's text size.
    readonly property real unit: Look.px(1)
    readonly property real textSize: Math.round(10 * unit)

    Layout.fillWidth: true
    Layout.preferredHeight: Math.round(width * 9 / 16)
    radius: Look.radius.control
    // What shows behind a missing wallpaper.
    color: colors.background
    border.width: Look.borderWidth
    border.color: Theme.activePalette.border

    Image {
        id: image
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        // Decode at the preview's size: the source files are up to ~10 MB.
        sourceSize.width: Math.max(1, root.width)
        sourceSize.height: Math.max(1, root.height)
        source: root.source
    }

    component Label: Text {
        color: root.colors.foreground
        font.family: Theme.activeFont
        font.pixelSize: root.textSize
        elide: Text.ElideRight
    }
    component Pill: Rectangle {
        property alias text: label.text
        property color textColor
        implicitWidth: label.implicitWidth + 12 * root.unit
        implicitHeight: 18 * root.unit
        radius: 4 * root.unit
        Label { id: label; anchors.centerIn: parent; color: parent.textColor }
    }

    // The bar.
    Rectangle {
        id: bar
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 20 * root.unit
        color: Theme.surface(root.colors.background)

        Row {
            anchors { left: parent.left; leftMargin: 8 * root.unit; verticalCenter: parent.verticalCenter }
            spacing: 5 * root.unit
            Repeater {
                model: 4
                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: index === 0 ? 14 * root.unit : 6 * root.unit
                    height: 6 * root.unit
                    radius: height / 2
                    color: index === 0 ? root.colors.primary : root.colors.mutedForeground
                }
            }
        }
        Label {
            anchors.centerIn: parent
            text: "21:00"
            font.bold: true
        }
        Label {
            anchors { right: parent.right; rightMargin: 8 * root.unit; verticalCenter: parent.verticalCenter }
            text: Icons.lock + "  " + Icons.bell
            font.family: Theme.iconFont
            color: root.colors.mutedForeground
        }
        Rectangle {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: Look.borderWidth
            color: root.colors.border
        }
    }

    // A popup.
    Rectangle {
        anchors { right: parent.right; top: bar.bottom; margins: 8 * root.unit }
        width: Math.min(parent.width * 0.5, 210 * root.unit)
        height: popup.implicitHeight + 20 * root.unit
        radius: Look.radius.surface
        color: Theme.surface(root.colors.background)
        border.width: Look.borderWidth
        border.color: root.colors.border

        ColumnLayout {
            id: popup
            anchors { fill: parent; margins: 10 * root.unit }
            spacing: 7 * root.unit

            Label { text: "Settings"; font.bold: true; Layout.fillWidth: true }
            Label {
                text: "Muted text, for details"
                color: root.colors.mutedForeground
                Layout.fillWidth: true
            }
            // A focused field.
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 20 * root.unit
                radius: 4 * root.unit
                color: "transparent"
                border.width: Math.max(1, root.unit)
                border.color: root.colors.ring
                Label {
                    anchors { left: parent.left; leftMargin: 6 * root.unit; verticalCenter: parent.verticalCenter }
                    text: "Typed text"
                }
            }
            // A toggle, on and off.
            RowLayout {
                Layout.fillWidth: true
                spacing: 6 * root.unit
                Label { text: "Toggle"; Layout.fillWidth: true }
                Repeater {
                    model: [true, false]
                    Rectangle {
                        implicitWidth: 22 * root.unit
                        implicitHeight: 12 * root.unit
                        radius: height / 2
                        color: modelData ? root.colors.primary : root.colors.input
                        Rectangle {
                            width: parent.height - 4 * root.unit
                            height: width
                            radius: width / 2
                            anchors.verticalCenter: parent.verticalCenter
                            x: modelData ? parent.width - width - 2 * root.unit : 2 * root.unit
                            color: modelData ? root.colors.primaryForeground : root.colors.mutedForeground
                        }
                    }
                }
            }
            // A meter.
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 5 * root.unit
                radius: height / 2
                color: root.colors.muted
                Rectangle {
                    width: parent.width * 0.6
                    height: parent.height
                    radius: parent.radius
                    color: root.colors.primary
                }
            }
            // The chart colours.
            RowLayout {
                Layout.fillWidth: true
                spacing: 3 * root.unit
                Repeater {
                    model: ["chart1", "chart2", "chart3", "chart4", "chart5"]
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 5 * root.unit
                        radius: height / 2
                        color: root.colors[modelData]
                    }
                }
            }
            // Buttons: primary, outline, hovered, destructive.
            Flow {
                Layout.fillWidth: true
                spacing: 4 * root.unit
                Pill { text: "Save"; color: root.colors.primary; textColor: root.colors.primaryForeground }
                Pill { text: "Cancel"; color: "transparent"; textColor: root.colors.foreground
                       border.width: Math.max(1, root.unit); border.color: root.colors.input }
                Pill { text: "Hover"; color: root.colors.accent; textColor: root.colors.accentForeground }
                Pill { text: "Delete"; color: "transparent"; textColor: root.colors.destructive }
            }
        }
    }

    // No wallpaper, or one that won't load.
    Pill {
        anchors { left: parent.left; bottom: parent.bottom; margins: 8 * root.unit }
        visible: root.source === "" || image.status === Image.Error
        text: root.source === "" ? "No wallpaper" : "Can't load the wallpaper"
        color: Theme.surface(root.colors.background)
        textColor: root.colors.mutedForeground
    }
}
