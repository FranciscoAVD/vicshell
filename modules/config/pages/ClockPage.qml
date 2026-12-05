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
    SettingRow {
        label: "Date format"
        description: "How the date next to the clock is shown"

        DateFormatSelect {}
    }
    SettingRow {
        label: "Timezone"
        // Failures (e.g. auth cancelled) replace the description.
        description: timezone.error || "System-wide; asks for your password"

        TimezoneSelect { id: timezone }
    }
}
