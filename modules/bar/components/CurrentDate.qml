import QtQuick
import Quickshell
import qs.components
import qs.config

// Today's date in Settings.clock.dateFormat. Shown next to the Clock; rolls over at midnight.
// (Not named Date.qml, which would shadow JavaScript's Date.)
StyledText {
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    text: Qt.formatDateTime(clock.date, Settings.clock.dateFormat)
}
