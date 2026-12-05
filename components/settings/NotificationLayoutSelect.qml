import QtQuick
import qs.components
import qs.config

// Select bound to Settings.notifications.layout: toasts one after another
// (spread) or piled up with the newest on top (stack).
Select {
    readonly property var options: [
        { name: "Spread", value: "spread" },
        { name: "Stack", value: "stack" },
    ]

    model: options
    currentIndex: Math.max(0, options.findIndex(o => o.value === Settings.notifications.layout))
    onActivated: index => Settings.notifications.layout = options[index].value
}
