import QtQuick
import qs.components
import qs.config

// Select bound to Settings.notifications.position: the corner, or the
// centre of the top or bottom edge, where toasts appear.
Select {
    readonly property var positions: ["top-left", "top-center", "top-right",
                                      "bottom-left", "bottom-center", "bottom-right"]

    model: positions
    currentIndex: Math.max(0, positions.indexOf(Settings.notifications.position))
    // "bottom-center" -> "Bottom center"
    labelOf: position => position.charAt(0).toUpperCase() + position.slice(1).replace("-", " ")
    onActivated: index => Settings.notifications.position = positions[index]
}
