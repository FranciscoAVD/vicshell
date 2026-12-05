import QtQuick
import qs.components
import qs.config

// Select bound to Settings.notifications.timeout: seconds a toast stays
// when the app doesn't set its own timeout. A value set by hand in
// settings.json that isn't a preset is added so it still shows as selected.
Select {
    readonly property var presets: [3, 5, 8, 10, 15, 30]
    readonly property int current: Settings.notifications.timeout

    model: presets.includes(current) ? presets : presets.concat([current]).sort((a, b) => a - b)
    currentIndex: model.indexOf(current)
    labelOf: seconds => `${seconds} seconds`
    onActivated: index => Settings.notifications.timeout = model[index]
}
