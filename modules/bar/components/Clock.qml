import QtQuick
import Quickshell
import qs.components
import qs.config

// Current time (12/24h per Settings.clock.use24h, updates every minute).
StyledText {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Settings.clock.use24h ? "HH:mm" : "h:mm AP")
}
