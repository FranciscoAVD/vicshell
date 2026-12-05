import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config

// Desktop wallpaper drawn on the background layer of every screen.
// Follows Theme.activePalette and cross-fades when it changes.
Variants {
    model: Quickshell.screens

    PanelWindow {
        id: win
        required property var modelData
        screen: modelData

        WlrLayershell.layer: WlrLayer.Background
        WlrLayershell.namespace: "vicshell-background"
        exclusionMode: ExclusionMode.Ignore
        anchors { top: true; bottom: true; left: true; right: true }

        color: Theme.activePalette.background
        Behavior on color { ColorAnimation { duration: 400 } }

        readonly property string source: Theme.activePalette.wallpaper
            ? Theme.wallpaperDir + Theme.activePalette.wallpaper
            : ""

        // Two images: the new one loads in the background and fades in
        // over the old one, then they swap roles.
        property Image front: imgA
        property Image back: imgB

        onSourceChanged: {
            back.source = source
            if (!source || back.status === Image.Ready) swap()
        }

        function swap() {
            back.z = 1; front.z = 0
            back.opacity = source ? 1 : 0
            front.opacity = 0
            const t = front; front = back; back = t
        }

        component Wallpaper: Image {
            id: self
            anchors.fill: parent
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            // Decode at screen size: the source files are up to ~10 MB.
            sourceSize.width: win.width
            sourceSize.height: win.height
            opacity: 0
            Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
            onStatusChanged: {
                if (status === Image.Ready && self === win.back && String(self.source) === win.source)
                    win.swap()
            }
        }

        Wallpaper { id: imgA }
        Wallpaper { id: imgB }

        Component.onCompleted: {
            if (source) { front.source = source; front.opacity = 1 }
        }
    }
}
