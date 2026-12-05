import QtQuick
import qs.components
import qs.config

// Select bound to Settings.notifications.animation: the side toasts slide
// in from and back out to.
Select {
    readonly property var options: [
        { name: "Automatic (nearest edge)", value: "auto" },
        { name: "From the right", value: "right" },
        { name: "From the left", value: "left" },
        { name: "From the top", value: "top" },
        { name: "From the bottom", value: "bottom" },
        { name: "None", value: "none" },
    ]

    model: options
    currentIndex: Math.max(0, options.findIndex(o => o.value === Settings.notifications.animation))
    onActivated: index => Settings.notifications.animation = options[index].value
}
