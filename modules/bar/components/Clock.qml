import QtQuick
import Quickshell
import qs.components

// Current time (24h, updates every minute).
StyledText {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, "HH:mm")
}
