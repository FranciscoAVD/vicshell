import QtQuick
import qs.components
import qs.config

// Every font, each shown in itself; click one to make it active.
// Shared by the bar's theme popup and the config window.
FlexColumn {
    gap: Look.spacing.xs

    SectionHeader { icon: Icons.font; title: "Fonts" }

    Repeater {
        model: Theme.fonts

        delegate: PickerRow {
            required property string modelData

            active: modelData === Theme.activeFont
            onClicked: Settings.appearance.font = modelData

            StyledText {
                text: modelData
                font.family: modelData
            }
        }
    }
}
