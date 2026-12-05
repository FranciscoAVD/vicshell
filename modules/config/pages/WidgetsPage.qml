import QtQuick
import qs.components
import qs.components.settings
import qs.config

// One group per bar widget, in the bar's order: whether it shows in the
// bar, then its own settings.
FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.ai
        title: "AI"

        SettingRow {
            label: "Show in bar"
            description: "Claude's model and this week's token usage"

            Toggle {
                checked: Settings.bar.widgets.ai
                onToggled: checked => Settings.bar.widgets.ai = checked
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.memory
        title: "System"

        SettingRow {
            label: "Show in bar"
            description: "Hardware details and CPU, memory, GPU and disk usage"

            Toggle {
                checked: Settings.bar.widgets.system
                onToggled: checked => Settings.bar.widgets.system = checked
            }
        }
        SettingRow {
            label: "Temperature unit"
            description: "For the CPU and GPU temperatures"

            OptionSelect {
                options: [{ value: "celsius", label: "Celsius (°C)" }, { value: "fahrenheit", label: "Fahrenheit (°F)" }]
                value: Settings.system.temperatureUnit
                onPicked: value => Settings.system.temperatureUnit = value
            }
        }
        SettingRow {
            label: "Warning level"
            description: "Usage bars turn red past this"

            OptionSelect {
                options: [70, 80, 85, 90, 95].map(p => ({ value: p, label: `${p}%` }))
                value: Settings.system.warnAt
                onPicked: value => Settings.system.warnAt = value
            }
        }
        SettingRow {
            label: "Refresh rate"
            description: "How often usage updates while the popup is open"

            OptionSelect {
                options: [1, 2, 5, 10].map(s => ({ value: s, label: s === 1 ? "Every second" : `Every ${s} seconds` }))
                value: Settings.system.refreshSeconds
                onPicked: value => Settings.system.refreshSeconds = value
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.wifi4
        title: "Network"

        SettingRow {
            label: "Show in bar"
            description: "Connection details and Wi-Fi networks"

            Toggle {
                checked: Settings.bar.widgets.network
                onToggled: checked => Settings.bar.widgets.network = checked
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.clock
        title: "Alarms"

        SettingRow {
            label: "Show in bar"
            description: "Alarms and timers"

            Toggle {
                checked: Settings.bar.widgets.alarms
                onToggled: checked => Settings.bar.widgets.alarms = checked
            }
        }
        SettingRow {
            label: "Snooze length"
            description: "How long the zzz button on a ringing alarm waits"

            OptionSelect {
                options: [5, 10, 15, 20, 30].map(m => ({ value: m, label: `${m} minutes` }))
                value: Settings.alarms.snoozeMinutes
                onPicked: value => Settings.alarms.snoozeMinutes = value
            }
        }
        SettingRow {
            label: "Sound"
            description: "Plays on a loop until a ringing alarm or timer is acknowledged"

            AlarmSoundSelect {}
        }
        SettingRow {
            label: "Recent timers"
            description: "How many recent durations the timer tab keeps to start again"

            OptionSelect {
                options: [0, 3, 6, 10].map(n => ({ value: n, label: n === 0 ? "None" : `${n}` }))
                value: Settings.alarms.recentTimers
                onPicked: value => Settings.alarms.recentTimers = value
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.bell
        title: "Notifications"

        SettingRow {
            label: "Show in bar"
            description: "The notification center; toasts are set on the Notifications page"

            Toggle {
                checked: Settings.bar.widgets.notifications
                onToggled: checked => Settings.bar.widgets.notifications = checked
            }
        }
    }
}
