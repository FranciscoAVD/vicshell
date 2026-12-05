import QtQuick
import Quickshell.Io
import qs.components
import qs.config

// Popup showing the current month from `cal`, with today highlighted.
BarPopup {
    id: root

    property string calOutput: ""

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

    StyledText {
        textFormat: Text.StyledText
        size: "lg"
        // Binding, so the highlight follows palette changes while open.
        text: root.toStyledText(root.calOutput)
    }
}
