import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// The window the palette editor and the new palette window share: a
// scrolling body (this item's children) over a footer with a status line,
// Cancel and Save. Floats and centres through Hyprland's window rule on its
// title ("vicshell ...").
FloatingWindow {
    id: root

    default property alias content: body.content
    // Footer: what there is to save, and whether Save is enabled.
    property string status: ""
    property bool canSave: false

    signal saved()
    signal cancelled()

    visible: true
    color: "transparent"
    implicitWidth: Look.px(560)
    implicitHeight: Look.px(640)

    // As in ConfigWindow: Hyprland ignores later size requests, so follow
    // text size changes by resizing through it.
    Connections {
        target: Theme
        function onTextScaleChanged() { resize.running = true }
    }
    Process {
        id: resize
        readonly property string target: `window = 'title:^${root.title}$'`
        command: ["hyprctl", "eval",
            `hl.dispatch(hl.dsp.window.resize({ x = ${root.implicitWidth}, y = ${root.implicitHeight}, ${target} }));`
            + ` hl.dispatch(hl.dsp.window.center({ ${target} }))`]
    }

    Box {
        anchors.fill: parent
        padding: Look.spacing.none
        radius: 0
        color: Theme.surface(Theme.activePalette.background)

        ColumnLayout {
            anchors.fill: parent
            spacing: 0

            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentHeight: body.implicitHeight + Look.padding.surface * 2
                boundsBehavior: Flickable.StopAtBounds

                FlexColumn {
                    id: body
                    x: Look.padding.surface
                    y: Look.padding.surface
                    width: parent.width - Look.padding.surface * 2
                    gap: Look.gap.section
                }
            }

            Separator { Layout.fillWidth: true }

            FlexRow {
                Layout.fillWidth: true
                Layout.margins: Look.padding.surface
                gap: Look.gap.items

                StyledText {
                    Layout.fillWidth: true
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: root.status
                }
                Button {
                    text: "Cancel"
                    onClicked: root.cancelled()
                }
                Button {
                    variant: "primary"
                    text: "Save"
                    enabled: root.canSave
                    onClicked: root.saved()
                }
            }
        }
    }
}
