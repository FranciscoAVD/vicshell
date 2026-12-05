import QtQuick
import Quickshell
import qs.components
import qs.config

// Today's date in Settings.clock.dateFormat. Shown next to the Clock; rolls over at midnight.
// (Not named Date.qml, which would shadow JavaScript's Date.)
// On a vertical bar the format doesn't fit, so it shows weekday over day.
StyledText {
    property bool vertical: false

    horizontalAlignment: Text.AlignHCenter

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, vertical ? "ddd\ndd" : Settings.clock.dateFormat)
}
