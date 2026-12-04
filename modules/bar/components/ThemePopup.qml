import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Theme picker: every palette (with colour swatches) and every font (shown
// in itself). The active ones are highlighted; click one to switch to it.
BarPopup {
    id: root

    // qs ipc -c vicshell call themePopup toggle
    IpcHandler {
        target: "themePopup"
        function toggle(): void { root.toggle() }
    }

    FlexRow {
        gap: Look.spacing.xl

        FlexColumn {
            Layout.alignment: Qt.AlignTop
            gap: Look.spacing.xs

            FlexRow {
                gap: Look.iconSpacing
                Icon { icon: Icons.palette; color: Theme.activePalette.accent }
                StyledText { text: "Themes"; size: "sm"; color: Theme.activePalette.accent }
            }

            Repeater {
                model: Theme.palettes

                delegate: PickerRow {
                    id: paletteRow
                    required property var modelData
                    required property int index

                    active: index === Theme.paletteIdx
                    onClicked: Theme.paletteIdx = index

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

        FlexColumn {
            Layout.alignment: Qt.AlignTop
            gap: Look.spacing.xs

            FlexRow {
                gap: Look.iconSpacing
                Icon { icon: Icons.font; color: Theme.activePalette.accent }
                StyledText { text: "Fonts"; size: "sm"; color: Theme.activePalette.accent }
            }

            Repeater {
                model: Theme.fonts

                delegate: PickerRow {
                    required property string modelData
                    required property int index

                    active: index === Theme.fontIdx
                    onClicked: Theme.fontIdx = index

                    StyledText {
                        text: modelData
                        font.family: modelData
                    }
                }
            }
        }
    }
}
