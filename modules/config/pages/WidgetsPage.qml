import QtQuick
import qs.components
import qs.components.settings
import qs.config

// One group per bar widget, in the bar's order. The switch in each
// heading turns the widget on or off; "In the drawer" puts it behind the
// bar's drawer button instead of on the bar; its settings follow.
FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.ai
        title: "AI"
        switchable: true
        checked: Settings.bar.widgets.ai
        onToggled: checked => Settings.bar.widgets.ai = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.ai
                onToggled: checked => Settings.bar.drawer.ai = checked
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.memory
        title: "System"
        switchable: true
        checked: Settings.bar.widgets.system
        onToggled: checked => Settings.bar.widgets.system = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.system
                onToggled: checked => Settings.bar.drawer.system = checked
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
            description: "How often usage updates"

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
        switchable: true
        checked: Settings.bar.widgets.network
        onToggled: checked => Settings.bar.widgets.network = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.network
                onToggled: checked => Settings.bar.drawer.network = checked
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.camera
        title: "Screen capture"
        switchable: true
        checked: Settings.bar.widgets.capture
        onToggled: checked => Settings.bar.widgets.capture = checked
        SettingRow {
            label: "In the drawer"
            description: "Comes out onto the bar while recording"

            Toggle {
                checked: Settings.bar.drawer.capture
                onToggled: checked => Settings.bar.drawer.capture = checked
            }
        }
        SettingRow {
            label: "Record desktop audio"
            description: "Include what's playing in screen recordings"

            Toggle {
                checked: Settings.capture.recordAudio
                onToggled: checked => Settings.capture.recordAudio = checked
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.clipboard
        title: "Clipboard"
        switchable: true
        checked: Settings.bar.widgets.clipboard
        onToggled: checked => Settings.bar.widgets.clipboard = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.clipboard
                onToggled: checked => Settings.bar.drawer.clipboard = checked
            }
        }
        SettingRow {
            label: "Record history"
            description: "Keep what you copy, with cliphist"

            Toggle {
                checked: Settings.clipboard.record
                onToggled: checked => Settings.clipboard.record = checked
            }
        }
        SettingRow {
            label: "Keep"
            description: "Older entries are dropped"

            OptionSelect {
                options: [100, 250, 500, 1000].map(n => ({ value: n, label: `${n} entries` }))
                value: Settings.clipboard.maxItems
                onPicked: value => Settings.clipboard.maxItems = value
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.key
        title: "Passwords"
        switchable: true
        checked: Settings.bar.widgets.pass
        onToggled: checked => Settings.bar.widgets.pass = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.pass
                onToggled: checked => Settings.bar.drawer.pass = checked
            }
        }
        SettingRow {
            label: "Clear clipboard"
            description: "After copying a password or username"

            OptionSelect {
                options: [{ value: 15, label: "After 15 seconds" }, { value: 45, label: "After 45 seconds" },
                          { value: 90, label: "After 90 seconds" }, { value: 0, label: "Never" }]
                value: Settings.pass.clearSeconds
                onPicked: value => Settings.pass.clearSeconds = value
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.clock
        title: "Alarms"
        switchable: true
        checked: Settings.bar.widgets.alarms
        onToggled: checked => Settings.bar.widgets.alarms = checked
        SettingRow {
            label: "In the drawer"
            description: "Comes out onto the bar while one rings"

            Toggle {
                checked: Settings.bar.drawer.alarms
                onToggled: checked => Settings.bar.drawer.alarms = checked
            }
        }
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

    Separator {}

    SettingsGroup {
        icon: Icons.bell
        title: "Notifications"
        switchable: true
        checked: Settings.bar.widgets.notifications
        onToggled: checked => Settings.bar.widgets.notifications = checked
        SettingRow {
            label: "In the drawer"
            description: "Open it from the bar's drawer button"

            Toggle {
                checked: Settings.bar.drawer.notifications
                onToggled: checked => Settings.bar.drawer.notifications = checked
            }
        }
    }
}
