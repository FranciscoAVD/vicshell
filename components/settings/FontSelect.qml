import QtQuick
import qs.components
import qs.config

// Select bound to the active font; each option is shown in itself.
Select {
    model: Theme.fonts
    currentIndex: Theme.fonts.indexOf(Theme.activeFont)
    fontOf: font => font
    onActivated: index => Settings.appearance.font = Theme.fonts[index]
}
