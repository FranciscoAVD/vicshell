import QtQuick
import qs.components
import qs.config

// Every palette with its colour swatches; click one to make it active.
// Shared by the bar's theme popup and the config window.
FlexColumn {
    gap: Look.spacing.xs

    SectionHeader { icon: Icons.palette; title: "Themes" }

    Repeater {
        model: Theme.palettes

        delegate: PickerRow {
            id: paletteRow
            required property var modelData

            active: modelData.name === Theme.activePalette.name
            onClicked: Settings.appearance.palette = modelData.name

            Repeater {
                model: ["bg", "primary", "accent", "accent2"]

                delegate: Rectangle {
                    required property string modelData

                    implicitWidth: 10
                    implicitHeight: 10
                    radius: 2
                    color: paletteRow.modelData[modelData]
                    border.width: 1
                    border.color: Theme.activePalette.fg
                }
            }
            StyledText { text: paletteRow.modelData.name }
        }
    }
}
