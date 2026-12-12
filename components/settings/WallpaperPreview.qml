import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.components
import qs.config

// A wallpaper shown full width at 16:9, under the setting that picks it.
// `source` is its file URL (Theme.wallpaperUrl); empty shows a placeholder.
ClippingRectangle {
    id: root

    property string source

    Layout.fillWidth: true
    Layout.preferredHeight: visible ? Math.round(width * 9 / 16) : 0
    radius: Look.radius.control
    color: Theme.activePalette.muted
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

    // No wallpaper, or one that won't load.
    FlexColumn {
        anchors.centerIn: parent
        visible: root.source === "" || image.status === Image.Error
        gap: Look.gap.label

        Icon {
            Layout.alignment: Qt.AlignHCenter
            icon: Icons.image
            size: "2xl"
            color: Theme.activePalette.mutedForeground
        }
        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: root.source === "" ? "No wallpaper" : "Can't load the wallpaper"
            size: "sm"
            color: Theme.activePalette.mutedForeground
        }
    }
}
