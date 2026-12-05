import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.bar
        title: "Placement"

        SettingRow {
            label: "Position"
            description: "Screen edge the bar sits on"
            BarPositionSelect {}
        }
        SettingRow {
            label: "Floating"
            description: "Gap and rounded corners; off sticks it to the screen edge"

            Toggle {
                checked: Settings.bar.floating
                onToggled: checked => Settings.bar.floating = checked
            }
        }
    }
}
