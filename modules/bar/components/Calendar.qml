import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.components
import qs.config

// Popup showing the current month from `cal`, with today highlighted.
// Opens above anchorItem (horizontally centred on it); clicking anywhere
// outside the popup and the bar closes it.
PopupWindow {
    id: root

    required property Item anchorItem
    // Windows clicks are allowed in without closing the popup (e.g. the bar,
    // so the toggle button keeps working).
    property var grabWindows: []

    property string calOutput: ""

    function toggle() {
        visible = !visible
    }

    color: "transparent"
    implicitWidth: box.implicitWidth
    implicitHeight: box.implicitHeight

    anchor.item: anchorItem
    // Full-size rect shifted up by a small gap; Edges.Top anchors to its
    // top-centre point, and Gravity.Top grows the popup upward from there.
    anchor.rect.x: 0
    anchor.rect.y: -Look.spacing.md
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top

    // Re-run cal on every open so the month/today highlight is never stale.
    onVisibleChanged: if (visible) cal.running = true

    Process {
        id: cal
        command: ["cal", "--color=always"]
        stdout: StdioCollector {
            onStreamFinished: root.calOutput = this.text
        }
    }

    // cal marks today with reverse video (ESC[7m ... ESC[0m). Turn that into
    // a coloured span and keep the column alignment with &nbsp;/<br>.
    function toStyledText(raw) {
        const highlight = Theme.activePalette.primary
        return raw.replace(/\s+$/, "")
            .replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
            .replace(/ /g, "&nbsp;")
            .replace(/\x1b\[7m(.*?)\x1b\[0?m/g,
                     `<b><font color="${highlight}">$1</font></b>`)
            .replace(/\x1b\[[0-9;]*m/g, "")
            .replace(/\n/g, "<br>")
    }

    // qs ipc -c vicshell call calendar toggle
    IpcHandler {
        target: "calendar"
        function toggle(): void { root.toggle() }
    }

    HyprlandFocusGrab {
        active: root.visible
        windows: [root].concat(root.grabWindows)
        onCleared: root.visible = false
    }

    Box {
        id: box
        anchors.fill: parent
        padding: Look.spacing.xl
        border.width: Look.borderWidth
        border.color: Theme.activePalette.primary

        StyledText {
            textFormat: Text.StyledText
            // Binding, so the highlight follows palette changes while open.
            text: root.toStyledText(root.calOutput)
        }
    }
}
