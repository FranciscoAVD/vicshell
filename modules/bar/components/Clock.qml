import QtQuick
import Quickshell
import qs.components
import qs.config

// Current time (12/24h per Settings.clock.use24h, updates every minute).
// On a vertical bar the parts are stacked: hours over minutes (over AM/PM).
StyledText {
    property bool vertical: false

    horizontalAlignment: Text.AlignHCenter

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Settings.clock.use24h
        ? (vertical ? "HH\nmm" : "HH:mm")
        : (vertical ? "h\nmm\nAP" : "h:mm AP"))
}
