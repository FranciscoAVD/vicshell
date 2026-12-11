import QtQuick
import QtQuick.Layouts
import Quickshell.Widgets
import qs.components
import qs.config

// A wallpaper shown full width at 16:9, under the setting that picks it.
// `source` is its file URL (Theme.wallpaperUrl); hidden when empty.
ClippingRectangle {
    id: root

    property string source

    visible: source !== ""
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

    StyledText {
        anchors.centerIn: parent
        visible: image.status === Image.Error
        text: "Can't load the wallpaper"
        size: "sm"
        color: Theme.activePalette.mutedForeground
    }
}
