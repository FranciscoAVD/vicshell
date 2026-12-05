import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.timer
        title: "Alarms"

        SettingRow {
            label: "Snooze"
            description: "How long an alarm snoozes"

            OptionSelect {
                options: [5, 10, 15, 20, 30].map(m => ({ value: m, label: `${m} minutes` }))
                value: Settings.alarms.snoozeMinutes
                onPicked: value => Settings.alarms.snoozeMinutes = value
            }
        }
        SettingRow {
            label: "Sound"
            description: "Plays on a loop until acknowledged"

            AlarmSoundSelect {}
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.timer
        title: "Timers"

        SettingRow {
            label: "Recent timers"
            description: "How many recent durations are kept"

            OptionSelect {
                options: [0, 3, 6, 10].map(n => ({ value: n, label: n === 0 ? "None" : `${n}` }))
                value: Settings.alarms.recentTimers
                onPicked: value => Settings.alarms.recentTimers = value
            }
        }
    }
}
