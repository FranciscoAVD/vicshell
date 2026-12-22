import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.components
import qs.config

// The login and lock screens' clock: the time, large, over the date
// (Settings.clock.use24h and dateFormat).
FlexColumn {
    gap: Look.gap.items

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    StyledText {
        Layout.alignment: Qt.AlignHCenter
        font.pointSize: Look.px(72)
        font.bold: true
        text: Qt.formatDateTime(clock.date, Settings.clock.use24h ? "HH:mm" : "h:mm AP")
    }
    StyledText {
        Layout.alignment: Qt.AlignHCenter
        size: "xl"
        text: Qt.formatDateTime(clock.date, Settings.clock.dateFormat)
    }
}
