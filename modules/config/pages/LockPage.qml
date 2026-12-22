import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.lock
        title: "Lock screen"

        SettingRow {
            label: "Lock after"
            description: "Time idle before lock"

            OptionSelect {
                options: [{ value: 0, label: "Never" }, { value: 5, label: "5 minutes" }, { value: 10, label: "10 minutes" },
                          { value: 15, label: "15 minutes" }, { value: 30, label: "30 minutes" }]
                value: Settings.idle.lockMinutes
                onPicked: value => Settings.idle.lockMinutes = value
            }
        }
        SettingRow {
            label: "Lock before suspend"
            description: "Wake up to the lock screen"

            Toggle {
                checked: Settings.idle.lockBeforeSleep
                onToggled: checked => Settings.idle.lockBeforeSleep = checked
            }
        }
    }
}
