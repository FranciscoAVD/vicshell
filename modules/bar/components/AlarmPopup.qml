import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Popup from the bar's alarm button: the alarms and timers, each with an
// on/off switch and a remove button, and a form to add an alarm (time,
// label, weekdays) or a timer (minutes, label).
BarPopup {
    id: root

    readonly property real contentWidth: 340
    // "alarm" or "timer": which form shows.
    property string mode: "alarm"
    // Weekdays picked for a new alarm (Sunday = 0).
    property var days: []
    // Ticks while open, for the timers' countdowns.
    property real now: Date.now()

    onVisibleChanged: if (visible) now = Date.now()

    Timer {
        running: root.visible
        repeat: true
        interval: 1000
        onTriggered: root.now = Date.now()
    }

    // qs ipc -c vicshell call alarms <function>
    IpcHandler {
        target: "alarms"
        function toggle(): void { root.toggle() }
        function timer(minutes: real): void { Alarms.addTimer(minutes, "Timer") }
        function ringNow(): void { Alarms.ring("Test alarm", "Ringing now") }
    }

    // "7:30" -> "07:30"; "" when it isn't a valid time.
    function parseTime(text) {
        const m = text.trim().match(/^([01]?\d|2[0-3]):?([0-5]\d)$/)
        return m ? `${m[1].padStart(2, "0")}:${m[2]}` : ""
    }

    function addAlarm() {
        const time = parseTime(timeField.text)
        if (!time) { timeField.invalid = true; return }
        Alarms.addTime(time, days, alarmLabel.text.trim())
        timeField.clear(); alarmLabel.clear()
        days = []
    }

    function addTimer(minutes) {
        if (!(minutes > 0)) { minutesField.invalid = true; return }
        Alarms.addTimer(minutes, timerLabel.text.trim())
        minutesField.clear(); timerLabel.clear()
    }

    // A small clickable label, for chips and buttons.
    component Chip: PickerRow {
        id: chip
        property string text
        Layout.fillWidth: false
        StyledText { text: chip.text; size: "sm" }
    }

    FlexColumn {
        gap: Look.gap.group

        StyledText {
            Layout.preferredWidth: root.contentWidth
            font.bold: true
            text: "Alarms"
        }

        StyledText {
            visible: Alarms.alarms.length === 0
            Layout.preferredWidth: root.contentWidth
            horizontalAlignment: Text.AlignHCenter
            color: Theme.activePalette.mutedForeground
            text: "No alarms"
        }

        // The alarms, enabled first, soonest first
        FlexColumn {
            visible: Alarms.alarms.length > 0
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.items

            Repeater {
                model: ScriptModel { values: Alarms.sorted }

                FlexRow {
                    id: row
                    required property var modelData
                    readonly property bool isTimer: modelData.kind === "timer"
                    readonly property color tint: modelData.enabled ? Theme.activePalette.foreground
                                                                    : Theme.activePalette.mutedForeground

                    Layout.fillWidth: true
                    gap: Look.gap.group

                    Icon {
                        icon: row.isTimer ? Icons.timer : Icons.clock
                        size: "lg"
                        color: row.modelData.enabled ? Theme.activePalette.primary : Theme.activePalette.mutedForeground
                    }
                    FlexColumn {
                        Layout.fillWidth: true
                        gap: Look.gap.label

                        StyledText {
                            size: "lg"
                            color: row.tint
                            // A running timer counts down; a paused one shows its length.
                            text: !row.isTimer ? row.modelData.time
                                : row.modelData.enabled ? Alarms.formatLeft(row.modelData.nextAt - root.now)
                                : `${row.modelData.minutes} min`
                        }
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: row.isTimer
                                ? `${row.modelData.label} · ${row.modelData.minutes} min`
                                : `${row.modelData.label} · ${Alarms.daysText(row.modelData.days)}`
                        }
                    }
                    Toggle {
                        checked: row.modelData.enabled
                        onToggled: checked => Alarms.setEnabled(row.modelData.id, checked)
                    }
                    BoxIconButton {
                        icon: Icons.trash
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                        onClicked: Alarms.remove(row.modelData.id)
                    }
                }
            }
        }

        Separator {}

        // Alarm | Timer
        FlexRow {
            gap: Look.gap.list

            Chip {
                text: "Alarm"
                active: root.mode === "alarm"
                onClicked: root.mode = "alarm"
            }
            Chip {
                text: "Timer"
                active: root.mode === "timer"
                onClicked: root.mode = "timer"
            }
        }

        // New alarm: time, label, weekdays
        FlexColumn {
            visible: root.mode === "alarm"
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.items

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.items

                TextField {
                    id: timeField
                    fieldWidth: 90
                    placeholder: "07:30"
                    onTextChanged: invalid = false
                    onAccepted: root.addAlarm()
                }
                TextField {
                    id: alarmLabel
                    Layout.fillWidth: true
                    fieldWidth: 120
                    placeholder: "Label (optional)"
                    onAccepted: root.addAlarm()
                }
            }

            // Weekdays, Monday first; none picked rings once.
            FlexRow {
                gap: Look.gap.list

                Repeater {
                    model: [1, 2, 3, 4, 5, 6, 0]

                    Chip {
                        required property int modelData
                        text: ["S", "M", "T", "W", "T", "F", "S"][modelData]
                        active: root.days.includes(modelData)
                        onClicked: root.days = active
                            ? root.days.filter(d => d !== modelData)
                            : root.days.concat([modelData])
                    }
                }
                StyledText {
                    Layout.leftMargin: Look.gap.items
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: Alarms.daysText(root.days)
                }
            }

            PickerRow {
                onClicked: root.addAlarm()
                Icon { icon: Icons.plus }
                StyledText { text: "Add alarm" }
            }
        }

        // New timer: a preset, or minutes and a label
        FlexColumn {
            visible: root.mode === "timer"
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.items

            FlexRow {
                gap: Look.gap.list

                Repeater {
                    model: [1, 5, 10, 25, 60]

                    Chip {
                        required property int modelData
                        text: `${modelData} min`
                        onClicked: root.addTimer(modelData)
                    }
                }
            }

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.items

                TextField {
                    id: minutesField
                    fieldWidth: 90
                    placeholder: "Minutes"
                    onTextChanged: invalid = false
                    onAccepted: root.addTimer(Number(text))
                }
                TextField {
                    id: timerLabel
                    Layout.fillWidth: true
                    fieldWidth: 120
                    placeholder: "Label (optional)"
                    onAccepted: root.addTimer(Number(minutesField.text))
                }
            }

            PickerRow {
                onClicked: root.addTimer(Number(minutesField.text))
                Icon { icon: Icons.plus }
                StyledText { text: "Start timer" }
            }
        }
    }
}
