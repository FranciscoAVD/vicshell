import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.spacing.lg

    SettingRow {
        label: "24-hour time"
        description: "Show 13:45 instead of 1:45 PM"

        Toggle {
            checked: Settings.clock.use24h
            onToggled: checked => Settings.clock.use24h = checked
        }
    }
}
