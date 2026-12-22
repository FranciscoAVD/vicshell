import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config

// The main colours of a wallpaper, as a row of swatches: click one to copy
// its hex. Worked out from a small copy of the image (median cut), so it's
// quick even for large files. `source` is the wallpaper's file URL; the row
// hides while there's none (or it won't load).
FlexColumn {
    id: root

    property string source
    property int count: 8

    // The colours, darkest first, as "#rrggbb".
    property var colors: []
    // The last one copied, shown until another is.
    property string copied: ""
    property string hovered: ""

    Layout.fillWidth: true
    gap: Look.gap.label
    readonly property bool shown: source !== "" && colors.length > 0
    onSourceChanged: { colors = []; copied = "" }

    // The wallpaper drawn into a 96×54 canvas (plenty for its main
    // colours) to read its pixels. Out of sight in a clipped, empty spot: a
    // hidden canvas reads back blank.
    Item {
        Layout.preferredWidth: 0
        Layout.preferredHeight: 0
        Layout.topMargin: -root.gap
        clip: true

        Canvas {
            id: canvas
            width: 96
            height: 54
            // The file it's loading or has loaded.
            property string loading: ""

            Connections {
                target: root
                function onSourceChanged() { canvas.load() }
            }
            Component.onCompleted: load()
            function load() {
                if (loading) unloadImage(loading)
                loading = root.source
                if (!loading) return
                if (isImageLoaded(loading)) requestPaint()
                else loadImage(loading)
            }
            onImageLoaded: requestPaint()
            onPaint: {
                if (!loading || !isImageLoaded(loading)) return
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                ctx.drawImage(loading, 0, 0, width, height)
                root.colors = root.mainColors(ctx.getImageData(0, 0, width, height).data)
            }
        }
    }

    // Median cut over the image's distinct colours: split them into `count`
    // boxes, each time halving the box with the widest spread along that
    // channel, and average each box. Each colour counts once (to 32 levels a
    // channel) however much of the image it covers, so a big plain
    // background doesn't crowd out the details.
    function mainColors(data) {
        const bins = new Map()
        for (let i = 0; i < data.length; i += 4) {
            if (data[i + 3] <= 128) continue
            const key = (data[i] >> 3) << 10 | (data[i + 1] >> 3) << 5 | data[i + 2] >> 3
            const bin = bins.get(key)
            if (bin) { bin[0] += data[i]; bin[1] += data[i + 1]; bin[2] += data[i + 2]; bin[3]++ }
            else bins.set(key, [data[i], data[i + 1], data[i + 2], 1])
        }
        const pixels = [...bins.values()].map(b => [b[0] / b[3], b[1] / b[3], b[2] / b[3]])
        if (pixels.length === 0) return []

        const spread = box => {
            let best = { channel: 0, range: -1 }
            for (let c = 0; c < 3; c++) {
                let lo = 255, hi = 0
                for (const p of box) { if (p[c] < lo) lo = p[c]; if (p[c] > hi) hi = p[c] }
                if (hi - lo > best.range) best = { channel: c, range: hi - lo }
            }
            return best
        }
        let boxes = [pixels]
        while (boxes.length < count) {
            let pick = -1, pickSpread = null
            boxes.forEach((box, i) => {
                if (box.length < 2) return
                const s = spread(box)
                if (pick < 0 || s.range > pickSpread.range) { pick = i; pickSpread = s }
            })
            if (pick < 0 || pickSpread.range === 0) break
            const box = boxes[pick].slice().sort((a, b) => a[pickSpread.channel] - b[pickSpread.channel])
            const mid = box.length >> 1
            boxes.splice(pick, 1, box.slice(0, mid), box.slice(mid))
        }

        const hex = v => Math.round(v).toString(16).padStart(2, "0")
        const luma = rgb => 0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
        return boxes
            .map(box => [0, 1, 2].map(c => box.reduce((sum, p) => sum + p[c], 0) / box.length))
            .sort((a, b) => luma(a) - luma(b))
            .map(rgb => "#" + rgb.map(hex).join(""))
            .filter((h, i, all) => all.indexOf(h) === i)
    }

    function copy(hex) {
        Quickshell.execDetached(["wl-copy", "--", hex])
        copied = hex
    }

    RowLayout {
        visible: root.shown
        Layout.fillWidth: true
        spacing: Look.spacing.xs

        Repeater {
            model: root.colors

            MouseArea {
                id: swatch
                required property string modelData
                Layout.fillWidth: true
                implicitHeight: Look.px(28)
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.copy(modelData)
                onContainsMouseChanged: root.hovered = containsMouse ? modelData : (root.hovered === modelData ? "" : root.hovered)
                activeFocusOnTab: true
                Keys.onPressed: event => {
                    if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                        root.copy(modelData)
                        event.accepted = true
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: Look.radius.control
                    color: swatch.modelData
                    border.width: swatch.containsMouse || swatch.activeFocus ? Look.borderWidth * 2 : Look.borderWidth
                    border.color: swatch.containsMouse || swatch.activeFocus ? Theme.activePalette.ring : Theme.activePalette.border
                }
            }
        }
    }
    StyledText {
        visible: root.shown
        text: root.hovered ? root.hovered + (root.hovered === root.copied ? " · copied" : " · click to copy")
            : root.copied ? `Copied ${root.copied}`
            : "Colours in the wallpaper: click one to copy its hex"
        size: "sm"
        color: Theme.activePalette.mutedForeground
    }
}
