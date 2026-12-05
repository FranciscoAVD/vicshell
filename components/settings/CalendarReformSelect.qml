import QtQuick
import qs.components
import qs.config

// Select bound to Settings.calendar.reform: when the calendar switches from
// Julian to Gregorian dates (cal --reform).
Select {
    readonly property var options: [
        { name: "1752 (British)", value: "1752" },
        { name: "Gregorian (ISO)", value: "gregorian" },
        { name: "Julian", value: "julian" },
    ]

    model: options
    currentIndex: Math.max(0, options.findIndex(o => o.value === Settings.calendar.reform))
    onActivated: index => Settings.calendar.reform = options[index].value
}
