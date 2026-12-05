import QtQuick
import qs.components
import qs.config

// Select bound to the active palette.
Select {
    model: Theme.palettes
    currentIndex: Theme.palettes.indexOf(Theme.activePalette)
    onActivated: index => Settings.appearance.palette = Theme.palettes[index].name
}
