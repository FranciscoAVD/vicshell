import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.cpu
        title: "System widget"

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
}
