import QtQuick
import qs.components
import qs.config

// Select bound to Settings.clock.dateFormat. Each option is shown as today's
// date in that format. A format set by hand in settings.json that isn't a
// preset is added to the end of the list so it still shows as selected.
Select {
    readonly property var presets: [
        "ddd MMM dd",     // Fri Dec 04
        "ddd d MMM",      // Fri 4 Dec
        "dddd, MMMM d",   // Friday, December 4
        "dddd d MMMM",    // Friday 4 December
        "yyyy-MM-dd",     // 2026-12-04
        "dd/MM/yyyy",     // 04/12/2026
        "MM/dd/yyyy",     // 12/04/2026
    ]
    readonly property string current: Settings.clock.dateFormat

    model: presets.includes(current) ? presets : presets.concat([current])
    currentIndex: model.indexOf(current)
    labelOf: format => Qt.formatDateTime(new Date(), format)
    onActivated: index => Settings.clock.dateFormat = model[index]
}
