import QtQuick
import qs.components
import qs.config

// Select bound to the active palette, among those in its genre (see
// GenreSelect), named without the genre ("Red" for "Berserk Red").
Select {
    readonly property var options: Theme.palettesIn(Theme.activePalette.genre ?? "")

    model: options
    currentIndex: options.indexOf(Theme.activePalette)
    labelOf: palette => Theme.shortName(palette)
    onActivated: index => Settings.appearance.palette = options[index].name
}
