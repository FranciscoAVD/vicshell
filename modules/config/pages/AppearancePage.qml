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
            Button {
                text: "Edit"
                onClicked: Ui.paletteEditorOpen = true
            }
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
                options: [{ value: "sm", label: "Small (10pt)" }, { value: "base", label: "Base (12pt)" }, { value: "md", label: "Medium (14pt)" },
                          { value: "lg", label: "Large (16pt)" }]
                value: Settings.appearance.textScale
                onPicked: value => Settings.appearance.textScale = value
            }
        }
        SettingRow {
            label: "Backgrounds"
            description: "Opacity for shell components"

            OptionSelect {
                options: [{ value: "solid", label: "Solid" }, { value: "subtle", label: "Subtle" },
                          { value: "translucent", label: "Translucent" }, { value: "glass", label: "Glass" }]
                value: Settings.appearance.background
                onPicked: value => Settings.appearance.background = value
            }
        }
        SettingRow {
            label: "Borders"
            description: "Width of every border and separator"
            BorderSelect {}
        }
    }
}
