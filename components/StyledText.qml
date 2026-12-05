import QtQuick
import qs.config

// Themed text: font family, size and colour come from Theme.
// size takes a Theme.fontSize token ("sm", "base", "lg").
Text {
    property string size: "base"

    font.family: Theme.activeFont
    font.pointSize: Theme.fontSize[size] ?? Theme.fontSize.base
    color: Theme.activePalette.foreground
}
