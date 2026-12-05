import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.group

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
}
