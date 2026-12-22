import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup from the bar's AI button: Claude Code's current model, and this
// week's tokens from the local transcripts: a bar per day, the week's total
// and the total per model.
BarPopup {
    id: root

    readonly property real contentWidth: Look.px(340)
    // Ticks while open, for the "used … ago" text.
    property real now: Date.now()

    onVisibleChanged: {
        ClaudeInfo.active = visible
        if (visible) now = Date.now()
    }

    Timer {
        running: root.visible
        repeat: true
        interval: 30000
        onTriggered: root.now = Date.now()
    }

    // qs ipc -p /usr/local/share/vicshell call claude toggle
    IpcHandler {
        target: "claude"
        function toggle(): void { root.toggle() }
    }

    component SectionTitle: StyledText {
        size: "sm"
        font.bold: true
        color: Theme.activePalette.mutedForeground
    }

    // The busiest day's tokens this week, for scaling the day bars.
    readonly property real maxDay: Math.max(0, ...ClaudeInfo.days.map(d => ClaudeInfo.total(d)))

    // "in 1K · out 260K · cache 71M"
    function breakdown(t) {
        if (!t) return ""
        const f = ClaudeInfo.formatTokens
        return `in ${f(t.input)} · out ${f(t.output)} · cache ${f(t.cacheWrite + t.cacheRead)}`
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: icon, model, plan and when it was last used
        FlexRow {
            gap: Look.gap.group

            Icon {
                icon: Icons.ai
                size: "lg"
                color: Theme.activePalette.primary
            }
            FlexColumn {
                gap: Look.gap.label
                StyledText {
                    font.bold: true
                    text: ClaudeInfo.loaded ? ClaudeInfo.model : "Loading…"
                }
                StyledText {
                    visible: ClaudeInfo.loaded
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: [
                        "Claude Code",
                        ClaudeInfo.subscription ? ClaudeInfo.subscription.charAt(0).toUpperCase() + ClaudeInfo.subscription.slice(1) : "",
                        ClaudeInfo.lastUsed > 0 ? `used ${ClaudeInfo.agoText(ClaudeInfo.lastUsed, root.now)}` : "",
                    ].filter(x => x).join(" · ")
                }
            }
        }

        Separator {}

        // This week: a bar per day, from Settings.clock.weekStart, scaled to
        // the busiest day
        FlexColumn {
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.items

            SectionTitle { text: "This week" }

            Repeater {
                model: ClaudeInfo.days

                FlexRow {
                    id: day
                    required property var modelData
                    required property int index
                    readonly property bool isToday: index === ClaudeInfo.today
                    readonly property bool future: index > ClaudeInfo.today
                    readonly property real tokens: ClaudeInfo.total(modelData)
                    Layout.fillWidth: true
                    gap: Look.gap.group

                    StyledText {
                        Layout.preferredWidth: Look.px(26)
                        size: "sm"
                        font.bold: day.isToday
                        color: day.isToday ? Theme.activePalette.foreground : Theme.activePalette.mutedForeground
                        text: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][Settings.weekDays[day.index]]
                    }
                    Gauge {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        implicitHeight: 6
                        // Relative to the busiest day, so a full bar isn't a warning.
                        warnAbove: 1
                        fraction: root.maxDay > 0 ? day.tokens / root.maxDay : 0
                    }
                    StyledText {
                        Layout.preferredWidth: Look.px(48)
                        horizontalAlignment: Text.AlignRight
                        size: "sm"
                        color: day.future ? Theme.activePalette.mutedForeground : Theme.activePalette.foreground
                        text: day.future ? "" : ClaudeInfo.formatTokens(day.tokens)
                    }
                }
            }

            // The week overall
            FlexColumn {
                Layout.fillWidth: true
                Layout.topMargin: Look.spacing.sm
                gap: Look.gap.label

                FlexRow {
                    Layout.fillWidth: true
                    StyledText { Layout.fillWidth: true; font.bold: true; text: "Week total" }
                    StyledText { font.bold: true; text: ClaudeInfo.formatTokens(ClaudeInfo.total(ClaudeInfo.week)) }
                }
                StyledText {
                    Layout.alignment: Qt.AlignRight
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: root.breakdown(ClaudeInfo.week)
                }
            }
        }

        // This week, per model, busiest first
        FlexColumn {
            visible: Object.keys(ClaudeInfo.models).length > 1
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.list

            SectionTitle { text: "By model" }

            Repeater {
                model: Object.entries(ClaudeInfo.models)
                    .sort((a, b) => ClaudeInfo.total(b[1]) - ClaudeInfo.total(a[1]))

                FlexRow {
                    required property var modelData
                    Layout.fillWidth: true
                    StyledText {
                        Layout.fillWidth: true
                        color: Theme.activePalette.mutedForeground
                        text: ClaudeInfo.modelLabel(modelData[0])
                    }
                    StyledText { text: ClaudeInfo.formatTokens(ClaudeInfo.total(modelData[1])) }
                }
            }
        }
    }
}
