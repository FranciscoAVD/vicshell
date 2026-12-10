import QtQuick
import qs.components
import qs.config

// Select over the palettes' genres (Theme.genres), showing the active
// palette's. Picking another genre switches to its first palette.
Select {
    model: Theme.genres
    currentIndex: Theme.genres.indexOf(Theme.activePalette.genre ?? "")
    labelOf: genre => genre || "None"
    onActivated: index => Settings.appearance.palette = Theme.palettesIn(Theme.genres[index])[0].name
}
