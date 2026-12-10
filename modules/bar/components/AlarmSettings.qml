import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config

// The Alarms widget's own rows in Settings › Widgets (see BarWidgets).
FlexColumn {
    Layout.fillWidth: true
    gap: Look.gap.group

    SettingRow {
        label: "Snooze"
        description: "Snooze duration for alarm"

        OptionSelect {
            options: [5, 10, 15, 20, 30].map(m => ({ value: m, label: `${m} minutes` }))
            value: Settings.alarms.snoozeMinutes
            onPicked: value => Settings.alarms.snoozeMinutes = value
        }
    }
    SettingRow {
        label: "Sound"
        description: "Sound for timers and alarms"

        AlarmSoundSelect {}
    }
    SettingRow {
        label: "Recent timers"
        description: "How many recent durations to keep"

        OptionSelect {
            options: [0, 3, 6, 10].map(n => ({ value: n, label: n === 0 ? "None" : `${n}` }))
            value: Settings.alarms.recentTimers
            onPicked: value => Settings.alarms.recentTimers = value
        }
    }
}
