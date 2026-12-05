import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.clock
        title: "Clock"

        SettingRow {
            label: "24-hour time"
            description: "Show 13:45 instead of 1:45 PM, in the bar and in alarms"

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
    }

    Separator {}

    SettingsGroup {
        icon: Icons.calendar
        title: "Calendar"

        SettingRow {
            label: "First day of week"
            description: "For the calendar, alarm repeat days and the AI widget's week"

            OptionSelect {
                options: [{ value: "monday", label: "Monday" }, { value: "sunday", label: "Sunday" }]
                value: Settings.clock.weekStart
                onPicked: value => Settings.clock.weekStart = value
            }
        }
        SettingRow {
            label: "Calendar reform"
            description: "When dates switch from Julian to Gregorian"

            CalendarReformSelect {}
        }
        SettingRow {
            label: "Show previous month"
            description: "Show the month before alongside the current one"

            Toggle {
                checked: Settings.calendar.showPrevious
                onToggled: checked => Settings.calendar.showPrevious = checked
            }
        }
        SettingRow {
            label: "Show next month"
            description: "Show the month after alongside the current one"

            Toggle {
                checked: Settings.calendar.showNext
                onToggled: checked => Settings.calendar.showNext = checked
            }
        }
        SettingRow {
            label: "Text size"
            description: "Size of the calendar's text"

            TextSizeSelect {
                value: Settings.calendar.textSize
                onPicked: value => Settings.calendar.textSize = value
            }
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.globe
        title: "Region"

        SettingRow {
            label: "Timezone"
            // Failures (e.g. auth cancelled) replace the description.
            description: timezone.error || "System-wide; asks for your password"

            TimezoneSelect { id: timezone }
        }
    }
}
