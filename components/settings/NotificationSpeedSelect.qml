import QtQuick
import qs.components
import qs.config

// Select bound to Settings.notifications.animationSpeed: how fast toasts
// slide in and out and the stack fans out.
Select {
    readonly property var options: [
        { name: "Slow", value: "slow" },
        { name: "Normal", value: "normal" },
        { name: "Fast", value: "fast" },
    ]

    model: options
    currentIndex: Math.max(0, options.findIndex(o => o.value === Settings.notifications.animationSpeed))
    onActivated: index => Settings.notifications.animationSpeed = options[index].value
}
