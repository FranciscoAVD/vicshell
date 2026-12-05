import QtQuick
import qs.components
import qs.config

// Select over fixed options: [{ value, label }]. Bind `value` to a setting
// and write it back in onPicked. A value set by hand in settings.json that
// isn't an option is added so it still shows as selected.
Select {
    id: root

    property var options: []
    property var value
    signal picked(var value)

    readonly property var all: options.some(o => o.value === value) || value === undefined
        ? options : options.concat([{ value, label: String(value) }])

    model: all
    currentIndex: Math.max(0, all.findIndex(o => o.value === value))
    labelOf: option => option.label
    onActivated: index => picked(all[index].value)
}
