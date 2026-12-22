import QtQuick
import qs.config

// The login and lock screens' background: the active palette's wallpaper
// (drawn here, not by Background, so it shows over windows too), dimmed
// into the palette's background colour (so it suits light themes too) for
// the clock's and the card's sake.
Item {
    id: root

    // How far the wallpaper fades into the background colour, 0–1.
    property real dim: 0.9

    Rectangle {
        anchors.fill: parent
        color: Theme.activePalette.background
    }
    Image {
        anchors.fill: parent
        source: Theme.wallpaperUrl(Theme.activePalette)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width
        sourceSize.height: root.height
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.activePalette.background
        opacity: root.dim
    }
}
