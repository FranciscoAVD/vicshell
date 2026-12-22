import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Popup from the bar's clock button, laid out like a phone's clock app:
//   Alarms  a list of big times with label · repeat and an on/off switch;
//           "+" or clicking an alarm opens an editor (time, repeat, label,
//           snooze) with Cancel / Save, and Delete when editing.
//   Timer   running timers with a progress ring, pause/resume and cancel;
//           a duration (hr, min, sec) and label to start a new one; recent
//           durations to start again with one click.
BarPopup {
    id: root

    readonly property real contentWidth: Look.px(340)
    // 0 = Alarms, 1 = Timer
    property int page: 0
    // The alarm being edited: null for the list, {} for a new one.
    property var editing: null
    // The editor's repeat days (Sunday = 0).
    property var editDays: []
    property bool editSnooze: true
    // Ticks while open, for the timers.
    property real now: Date.now()

    onVisibleChanged: if (visible) now = Date.now(); else editing = null

    Timer {
        running: root.visible && root.page === 1
        repeat: true
        interval: 250
        onTriggered: root.now = Date.now()
    }

    // qs ipc -p /usr/local/share/vicshell call alarms <function>
    IpcHandler {
        target: "alarms"
        function toggle(): void { root.toggle() }
        function timer(minutes: real): void { Alarms.startTimer(minutes * 60, "") }
        function ringNow(): void { Alarms.ring({ kind: "alarm", id: "", label: "Test alarm", body: "Ringing now", snooze: true }) }
    }

    // "7:30", "0730", "7:30 pm", "7pm" -> "07:30" / "19:30" / "19:00";
    // "" when it isn't a valid time. Either clock's style is accepted.
    function parseTime(text) {
        const m = text.trim().toLowerCase().match(/^(\d{1,2})(?::?([0-5]\d))?\s*([ap])?\.?m?\.?$/)
        if (!m) return ""
        let h = Number(m[1])
        const min = m[2] ?? (m[3] ? "00" : null)
        if (min === null) return ""
        if (m[3]) {
            if (h < 1 || h > 12) return ""
            h = h % 12 + (m[3] === "p" ? 12 : 0)
        } else if (h > 23) {
            return ""
        }
        return `${String(h).padStart(2, "0")}:${min}`
    }

    function openEditor(alarm) {
        editing = alarm ?? {}
        timeField.text = alarm ? Alarms.formatTime(alarm.time) : ""
        timeField.invalid = false
        labelField.text = alarm?.label ?? ""
        editDays = alarm?.days ?? []
        editSnooze = alarm?.snooze ?? true
    }

    function saveAlarm() {
        const time = parseTime(timeField.text)
        if (!time) { timeField.invalid = true; return }
        const fields = { time, days: editDays, label: labelField.text.trim(), snooze: editSnooze }
        if (editing.id) Alarms.updateAlarm(editing.id, fields)
        else Alarms.addAlarm(fields)
        editing = null
    }

    function startTimer() {
        const n = f => Math.max(0, Number(f.text) || 0)
        const total = n(hoursField) * 3600 + n(minutesField) * 60 + n(secondsField)
        if (total <= 0) { minutesField.invalid = true; return }
        Alarms.startTimer(total, timerLabel.text.trim())
        hoursField.clear(); minutesField.clear(); secondsField.clear(); timerLabel.clear()
    }

    // A small clickable label, for the weekday chips.
    component Chip: PickerRow {
        id: chip
        property string text
        Layout.fillWidth: false
        StyledText { text: chip.text; size: "sm" }
    }

    FlexColumn {
        gap: Look.gap.group

        SegmentedControl {
            Layout.preferredWidth: root.contentWidth
            model: ["Alarms", "Timer"]
            currentIndex: root.page
            onActivated: index => { root.page = index; root.editing = null }
        }

        // Alarms: list ---------------------------------------------------

        FlexColumn {
            visible: root.page === 0 && root.editing === null
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.items

            FlexRow {
                Layout.fillWidth: true
                StyledText {
                    Layout.fillWidth: true
                    font.bold: true
                    text: "Alarms"
                }
                BoxIconButton {
                    icon: Icons.plus
                    onClicked: root.openEditor(null)
                }
            }

            StyledText {
                visible: Alarms.alarms.length === 0
                Layout.fillWidth: true
                Layout.topMargin: Look.spacing.xl
                Layout.bottomMargin: Look.spacing.xl
                horizontalAlignment: Text.AlignHCenter
                color: Theme.activePalette.mutedForeground
                text: "No alarms"
            }

            Repeater {
                model: ScriptModel { values: Alarms.sortedAlarms }

                FlexColumn {
                    id: alarmRow
                    required property var modelData
                    required property int index
                    readonly property bool on: modelData.enabled || modelData.snoozeUntil > 0
                    Layout.fillWidth: true
                    gap: Look.gap.items

                    Separator { visible: alarmRow.index > 0 }

                    // Click to edit; the switch turns it on and off.
                    MouseArea {
                        id: alarmHit
                        Layout.fillWidth: true
                        implicitHeight: alarmContent.implicitHeight + Look.spacing.sm * 2
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.openEditor(alarmRow.modelData)
                        // Keyboard: Tab focuses it, Enter or Space clicks it.
                        activeFocusOnTab: true
                        Keys.onPressed: event => {
                            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                                clicked(null)
                                event.accepted = true
                            }
                        }
                        FocusRing {}

                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -Look.spacing.sm
                            radius: Look.radius.control
                            color: alarmHit.containsMouse ? Theme.activePalette.accent : "transparent"
                        }

                        FlexRow {
                            id: alarmContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            gap: Look.gap.group

                            FlexColumn {
                                Layout.fillWidth: true
                                gap: Look.gap.label

                                StyledText {
                                    size: "2xl"
                                    font.weight: Font.Light
                                    color: alarmRow.on ? Theme.activePalette.foreground : Theme.activePalette.mutedForeground
                                    text: Alarms.formatTime(alarmRow.modelData.time)
                                }
                                StyledText {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    size: "sm"
                                    color: Theme.activePalette.mutedForeground
                                    text: {
                                        const a = alarmRow.modelData
                                        const parts = [a.label || "Alarm"]
                                        if (a.days.length > 0) parts.push(Alarms.daysText(a.days))
                                        if (a.snoozeUntil > 0) parts.push("Snoozed")
                                        return parts.join(" · ")
                                    }
                                }
                            }
                            Toggle {
                                checked: alarmRow.on
                                onToggled: checked => Alarms.setEnabled(alarmRow.modelData.id, checked)
                            }
                        }
                    }
                }
            }
        }

        // Alarms: editor -------------------------------------------------

        FlexColumn {
            visible: root.page === 0 && root.editing !== null
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.group

            // Cancel   Add Alarm   Save
            Item {
                Layout.fillWidth: true
                implicitHeight: Math.max(cancelButton.implicitHeight, saveButton.implicitHeight)

                Button {
                    id: cancelButton
                    anchors.left: parent.left
                    variant: "ghost"
                    text: "Cancel"
                    onClicked: root.editing = null
                }
                StyledText {
                    anchors.centerIn: parent
                    font.bold: true
                    text: root.editing?.id ? "Edit Alarm" : "Add Alarm"
                }
                Button {
                    id: saveButton
                    anchors.right: parent.right
                    variant: "primary"
                    text: "Save"
                    onClicked: root.saveAlarm()
                }
            }

            TextField {
                id: timeField
                Layout.fillWidth: true
                fieldWidth: root.contentWidth
                placeholder: Settings.clock.use24h ? "Time, like 07:30" : "Time, like 7:30 AM"
                onTextChanged: invalid = false
                onAccepted: root.saveAlarm()
            }

            FlexColumn {
                Layout.fillWidth: true
                gap: Look.gap.items

                FlexRow {
                    Layout.fillWidth: true
                    StyledText { Layout.fillWidth: true; text: "Repeat" }
                    StyledText {
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                        text: Alarms.daysText(root.editDays)
                    }
                }
                // In week order (Settings.clock.weekStart)
                FlexRow {
                    gap: Look.gap.list
                    Repeater {
                        model: Settings.weekDays
                        Chip {
                            required property int modelData
                            text: ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][modelData]
                            active: root.editDays.includes(modelData)
                            onClicked: root.editDays = active
                                ? root.editDays.filter(d => d !== modelData)
                                : root.editDays.concat([modelData])
                        }
                    }
                }
            }

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.group
                StyledText { text: "Label" }
                TextField {
                    id: labelField
                    Layout.fillWidth: true
                    fieldWidth: Look.px(200)
                    placeholder: "Alarm"
                    onAccepted: root.saveAlarm()
                }
            }

            FlexRow {
                Layout.fillWidth: true
                StyledText { Layout.fillWidth: true; text: "Snooze" }
                Toggle {
                    checked: root.editSnooze
                    onToggled: checked => root.editSnooze = checked
                }
            }

            Button {
                visible: !!root.editing?.id
                Layout.fillWidth: true
                variant: "destructive"
                text: "Delete Alarm"
                onClicked: { Alarms.removeAlarm(root.editing.id); root.editing = null }
            }
        }

        // Timer ----------------------------------------------------------

        FlexColumn {
            visible: root.page === 1
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.group

            // Running and paused timers
            Repeater {
                model: ScriptModel { values: Alarms.timers; objectProp: "id" }

                FlexRow {
                    id: timerRow
                    required property var modelData
                    readonly property real msLeft: Alarms.timeLeft(modelData, root.now)
                    Layout.fillWidth: true
                    gap: Look.gap.group

                    FlexColumn {
                        Layout.fillWidth: true
                        gap: Look.gap.label

                        StyledText {
                            size: "2xl"
                            font.weight: Font.Light
                            font.features: { "tnum": 1 }
                            color: timerRow.modelData.paused ? Theme.activePalette.mutedForeground : Theme.activePalette.foreground
                            text: Alarms.formatDuration(timerRow.msLeft / 1000)
                        }
                        StyledText {
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: timerRow.modelData.label || Alarms.durationText(timerRow.modelData.duration)
                        }
                    }

                    BoxIconButton {
                        icon: Icons.close
                        color: Theme.activePalette.mutedForeground
                        onClicked: Alarms.cancelTimer(timerRow.modelData.id)
                    }

                    // Time left, with pause / resume in the middle
                    ProgressRing {
                        implicitWidth: Look.px(52)
                        implicitHeight: Look.px(52)
                        progress: timerRow.msLeft / (timerRow.modelData.duration * 1000)
                        color: timerRow.modelData.paused ? Theme.activePalette.mutedForeground : Theme.activePalette.primary

                        BoxIconButton {
                            icon: timerRow.modelData.paused ? Icons.play : Icons.pause
                            onClicked: timerRow.modelData.paused
                                ? Alarms.resumeTimer(timerRow.modelData.id)
                                : Alarms.pauseTimer(timerRow.modelData.id)
                        }
                    }
                }
            }

            Separator { visible: Alarms.timers.length > 0 }

            // New timer: hr min sec, label, Start
            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.group
                FlexRow {
                    gap: Look.gap.label
                    TextField {
                        id: hoursField
                        fieldWidth: Look.px(52)
                        placeholder: "0"
                        onTextChanged: hoursField.invalid = false
                        onAccepted: root.startTimer()
                    }
                    StyledText { size: "sm"; color: Theme.activePalette.mutedForeground; text: "hr" }
                }
                FlexRow {
                    gap: Look.gap.label
                    TextField {
                        id: minutesField
                        fieldWidth: Look.px(52)
                        placeholder: "0"
                        onTextChanged: minutesField.invalid = false
                        onAccepted: root.startTimer()
                    }
                    StyledText { size: "sm"; color: Theme.activePalette.mutedForeground; text: "min" }
                }
                FlexRow {
                    gap: Look.gap.label
                    TextField {
                        id: secondsField
                        fieldWidth: Look.px(52)
                        placeholder: "0"
                        onTextChanged: secondsField.invalid = false
                        onAccepted: root.startTimer()
                    }
                    StyledText { size: "sm"; color: Theme.activePalette.mutedForeground; text: "sec" }
                }
            }

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.items
                TextField {
                    id: timerLabel
                    Layout.fillWidth: true
                    fieldWidth: Look.px(200)
                    placeholder: "Label (optional)"
                    onAccepted: root.startTimer()
                }
                Button {
                    variant: "primary"
                    icon: Icons.play
                    text: "Start"
                    onClicked: root.startTimer()
                }
            }

            // Recents: start again with one click
            FlexColumn {
                visible: Alarms.recents.length > 0
                Layout.fillWidth: true
                gap: Look.gap.items

                StyledText {
                    Layout.topMargin: Look.spacing.sm
                    size: "sm"
                    font.bold: true
                    color: Theme.activePalette.mutedForeground
                    text: "Recents"
                }

                Repeater {
                    model: Alarms.recents

                    MouseArea {
                        id: recent
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: recentContent.implicitHeight + Look.spacing.sm * 2
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Alarms.startTimer(modelData.duration, modelData.label)
                        // Keyboard: Tab focuses it, Enter or Space clicks it.
                        activeFocusOnTab: true
                        Keys.onPressed: event => {
                            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                                clicked(null)
                                event.accepted = true
                            }
                        }
                        FocusRing {}

                        Rectangle {
                            anchors.fill: parent
                            radius: Look.radius.control
                            color: recent.containsMouse ? Theme.activePalette.accent : "transparent"
                        }

                        FlexRow {
                            id: recentContent
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: Look.spacing.sm
                            anchors.rightMargin: Look.spacing.sm
                            anchors.verticalCenter: parent.verticalCenter
                            gap: Look.gap.group

                            FlexColumn {
                                Layout.fillWidth: true
                                gap: Look.gap.label
                                StyledText {
                                    size: "xl"
                                    font.weight: Font.Light
                                    text: Alarms.formatDuration(recent.modelData.duration)
                                }
                                StyledText {
                                    size: "sm"
                                    color: Theme.activePalette.mutedForeground
                                    text: recent.modelData.label || Alarms.durationText(recent.modelData.duration)
                                }
                            }
                            Icon {
                                icon: Icons.play
                                color: Theme.activePalette.primary
                            }
                        }
                    }
                }
            }
        }
    }
}
