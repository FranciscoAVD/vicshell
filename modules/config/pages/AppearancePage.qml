import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.palette
        title: "Style"

        SettingRow {
            label: "Theme"
            description: "Colours and wallpaper"
            PaletteSelect {}
        }
        SettingRow {
            label: "Font"
            description: "Used for all text in the shell"
            FontSelect {}
        }
        SettingRow {
            label: "Borders"
            description: "Width of every border and separator"
            BorderSelect {}
        }
    }

    Separator {}

    SettingsGroup {
        icon: Icons.bar
        title: "Bar"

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

    Separator {}

    SettingsGroup {
        icon: Icons.bar
        title: "Bar widgets"

        SettingRow {
            label: "AI"
            description: "Claude's model and this week's token usage"

            Toggle {
                checked: Settings.bar.widgets.ai
                onToggled: checked => Settings.bar.widgets.ai = checked
            }
        }
        SettingRow {
            label: "System"
            description: "Hardware details and CPU, memory, GPU and disk usage"

            Toggle {
                checked: Settings.bar.widgets.system
                onToggled: checked => Settings.bar.widgets.system = checked
            }
        }
        SettingRow {
            label: "Network"
            description: "Connection details and Wi-Fi networks"

            Toggle {
                checked: Settings.bar.widgets.network
                onToggled: checked => Settings.bar.widgets.network = checked
            }
        }
        SettingRow {
            label: "Alarms"
            description: "Alarms and timers"

            Toggle {
                checked: Settings.bar.widgets.alarms
                onToggled: checked => Settings.bar.widgets.alarms = checked
            }
        }
        SettingRow {
            label: "Notifications"
            description: "The notification center"

            Toggle {
                checked: Settings.bar.widgets.notifications
                onToggled: checked => Settings.bar.widgets.notifications = checked
            }
        }
    }
}
