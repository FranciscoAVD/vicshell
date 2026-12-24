import QtQuick
import Quickshell.Widgets
import qs.config

// An icon an app provides, e.g. for the tray. One drawn in a single colour
// (often white, for dark panels) takes `color`, so it shows on any palette;
// others keep their colours.
Item {
    id: root

    property string source
    property real size: Look.px(18)
    property color color: Theme.activePalette.foreground
    // Drawn in a single colour, found out once it has loaded.
    property bool plain: false

    implicitWidth: size
    implicitHeight: size
    visible: source !== ""

    IconImage {
        anchors.fill: parent
        source: root.source
        asynchronous: true
        visible: !root.plain
    }

    // Looks through the icon for a second colour and, if there's none, shows
    // it in `color`.
    Canvas {
        id: canvas
        anchors.fill: parent
        opacity: root.plain ? 1 : 0

        readonly property string source: root.source
        readonly property color color: root.color
        onSourceChanged: { root.plain = false; load() }
        onColorChanged: requestPaint()
        Component.onCompleted: load()
        onImageLoaded: requestPaint()

        function load() {
            if (source === "") return
            if (isImageLoaded(source)) requestPaint()
            else loadImage(source)
        }
        onPaint: {
            if (source === "" || !isImageLoaded(source)) return
            const ctx = getContext("2d")
            ctx.globalCompositeOperation = "source-over"
            ctx.clearRect(0, 0, width, height)
            ctx.drawImage(source, 0, 0, width, height)
            root.plain = singleColor(ctx.getImageData(0, 0, width, height).data)
            if (!root.plain) return
            // Fill only where the icon is.
            ctx.globalCompositeOperation = "source-in"
            ctx.fillStyle = color
            ctx.fillRect(0, 0, width, height)
        }
        function singleColor(data) {
            const low = [255, 255, 255], high = [0, 0, 0]
            let seen = false
            for (let i = 0; i < data.length; i += 4) {
                // The colour of soft edges isn't reliable.
                if (data[i + 3] < 200) continue
                seen = true
                for (let c = 0; c < 3; c++) {
                    low[c] = Math.min(low[c], data[i + c])
                    high[c] = Math.max(high[c], data[i + c])
                }
            }
            return seen && high.every((h, c) => h - low[c] < 40)
        }
    }
}
