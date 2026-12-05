import QtQuick
import qs.components
import qs.config

// Select bound to Settings.bar.position: which screen edge the bar is on.
Select {
    readonly property var positions: ["top", "bottom", "left", "right"]

    model: positions
    currentIndex: positions.indexOf(Settings.bar.position)
    labelOf: position => position.charAt(0).toUpperCase() + position.slice(1)
    onActivated: index => Settings.bar.position = positions[index]
}
