import QtQuick
import qs.components
import qs.config

// Select bound to Settings.appearance.border: the one border width every
// component uses (see Look.borderWidths).
Select {
    readonly property var options: Object.keys(Look.borderWidths)

    model: options
    currentIndex: Math.max(0, options.indexOf(Settings.appearance.border))
    labelOf: name => `${name.charAt(0).toUpperCase()}${name.slice(1)} (${Look.borderWidths[name]}px)`
    onActivated: index => Settings.appearance.border = options[index]
}
