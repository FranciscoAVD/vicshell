import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup showing a month from `cal`, with today highlighted. Arrows in the
// header step to the previous and next month; it reopens on the current one.
BarPopup {
    id: root

    // Months away from the current one: -1 is last month, 1 is next month.
    property int monthOffset: 0
    property string calOutput: ""
    // A month change arrived while cal was still running; run it again.
    property bool stale: false

    // The month shown, as a Date on its 1st.
    readonly property date shownMonth: {
        const d = new Date()
        return new Date(d.getFullYear(), d.getMonth() + monthOffset, 1)
    }

    // cal's first line is the "Month Year" title; the rest is the grid.
    readonly property var calLines: calOutput.replace(/\s+$/, "").split("\n")

    // Re-run cal on every open so the month/today highlight is never stale.
    onVisibleChanged: if (visible) {
        monthOffset = 0
        refresh()
    }
    onMonthOffsetChanged: refresh()

    function refresh() {
        if (cal.running) stale = true
        else cal.running = true
    }

    Process {
        id: cal
        command: ["cal", "--color=always",
                  String(root.shownMonth.getMonth() + 1),
                  String(root.shownMonth.getFullYear())]
        stdout: StdioCollector {
            onStreamFinished: root.calOutput = this.text
        }
        onExited: if (root.stale) {
            root.stale = false
            running = true
        }
    }

    // cal marks today with reverse video (ESC[7m ... ESC[0m). Turn that into
    // a coloured span and keep the column alignment with &nbsp;/<br>.
    function toStyledText(raw) {
        const highlight = Theme.activePalette.primary
        return raw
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

    FlexColumn {
        FlexRow {
            Layout.fillWidth: true

            IconButton {
                icon: Icons.chevronLeft
                onClicked: root.monthOffset--
            }
            StyledText {
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                size: "lg"
                text: root.calLines[0].replace(/\x1b\[[0-9;]*m/g, "").trim()
            }
            IconButton {
                icon: Icons.chevronRight
                onClicked: root.monthOffset++
            }
        }

        StyledText {
            textFormat: Text.StyledText
            size: "lg"
            // Binding, so the highlight follows palette changes while open.
            text: root.toStyledText(root.calLines.slice(1).join("\n"))
        }
    }
}
