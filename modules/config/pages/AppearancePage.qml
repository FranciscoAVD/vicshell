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
            label: "Genre"
            description: "A set of themes and their wallpapers"
            GenreSelect {}
        }
        SettingRow {
            label: "Theme"
            description: "Colours and wallpaper"
            PaletteSelect {}
            // Edit this theme, or make a new one, in the palette editor.
            BoxIconButton {
                icon: Icons.pencil
                padding: Look.spacing.sm
                onClicked: Ui.paletteEditorOpen = true
            }
            BoxIconButton {
                icon: Icons.plus
                padding: Look.spacing.sm
                onClicked: Ui.newPaletteOpen = true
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
        SettingRow {
            label: "Corners"
            description: "Rounding of the bar, widgets and windows"

            OptionSelect {
                options: [{ value: 0, label: "None (0px)" }, { value: 4, label: "Small (4px)" }, { value: 8, label: "Base (8px)" },
                          { value: 12, label: "Medium (12px)" }, { value: 16, label: "Large (16px)" }]
                value: Settings.appearance.cornerRadius
                onPicked: value => Settings.appearance.cornerRadius = value
            }
        }
    }
}
