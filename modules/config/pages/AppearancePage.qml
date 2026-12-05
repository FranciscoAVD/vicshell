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
            label: "Text size"
            description: "Scales all text and icons in the shell"

            OptionSelect {
                options: [{ value: "base", label: "Base (×1.0)" }, { value: "md", label: "Medium (×1.05)" },
                          { value: "lg", label: "Large (×1.15)" }]
                value: Settings.appearance.textScale
                onPicked: value => Settings.appearance.textScale = value
            }
        }
        SettingRow {
            label: "Borders"
            description: "Width of every border and separator"
            BorderSelect {}
        }
    }
}
