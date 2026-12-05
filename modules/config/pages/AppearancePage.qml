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
}
