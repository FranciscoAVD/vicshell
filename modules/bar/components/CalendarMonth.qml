import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// One month from `cal`: a "Month Year" title over the day grid, with today
// highlighted. The ‹ › arrows are optional so several months can sit side
// by side with arrows only on the outer ones.
FlexColumn {
    id: root

    // The month to show, as a Date on its 1st.
    required property date month
    // Gregorian reform passed to cal --reform: 1752 | gregorian | julian.
    property string reform: "1752"
    // First day of the week: monday | sunday
    property string weekStart: "monday"
    // Theme.fontSize token for the title and grid.
    property string size: "lg"
    // Change to re-run cal (e.g. on popup open, so today's highlight is fresh).
    property int refreshToken: 0
    property bool showPrevious: false
    property bool showNext: false

    signal previous()
    signal next()

    property string calOutput: ""
    // A change arrived while cal was still running; run it again.
    property bool stale: false

    // cal's first line is the "Month Year" title; the rest is the grid.
    readonly property var calLines: calOutput.replace(/\s+$/, "").split("\n")

    Component.onCompleted: refresh()
    onMonthChanged: refresh()
    onReformChanged: refresh()
    onWeekStartChanged: refresh()
    onRefreshTokenChanged: refresh()

    function refresh() {
        if (cal.running) stale = true
        else run()
    }

    // The command is built here rather than bound: a change handler (like
    // onMonthChanged) can run before a binding on the same change updates,
    // which ran cal for the previous month and left the grid a click behind.
    function run() {
        cal.command = ["cal", "--color=always", "--reform=" + reform,
                       weekStart === "sunday" ? "--sunday" : "--monday",
                       String(month.getMonth() + 1), String(month.getFullYear())]
        cal.running = true
    }

    Process {
        id: cal
        stdout: StdioCollector {
            onStreamFinished: root.calOutput = this.text
        }
        onExited: if (root.stale) {
            root.stale = false
            root.run()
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

    FlexRow {
        Layout.fillWidth: true

        // Hidden arrows keep their space (opacity, not visible) so every
        // month's title stays centred over its grid.
        BoxIconButton {
            icon: Icons.chevronLeft
            opacity: root.showPrevious ? 1 : 0
            enabled: root.showPrevious
            onClicked: root.previous()
        }
        StyledText {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignHCenter
            size: root.size
            text: root.calLines[0].replace(/\x1b\[[0-9;]*m/g, "").trim()
        }
        BoxIconButton {
            icon: Icons.chevronRight
            opacity: root.showNext ? 1 : 0
            enabled: root.showNext
            onClicked: root.next()
        }
    }

    StyledText {
        textFormat: Text.StyledText
        size: root.size
        // Binding, so the highlight follows palette changes while open.
        text: root.toStyledText(root.calLines.slice(1).join("\n"))
    }
}
