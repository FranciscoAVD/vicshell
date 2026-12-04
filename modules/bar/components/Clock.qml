import QtQuick
import Quickshell
import qs.components
import qs.config

// Clock icon + current time (24h, updates every minute).
FlexRow {
    gap: Look.iconSpacing

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Icon { icon: Icons.clock }
    StyledText { text: Qt.formatDateTime(clock.date, "HH:mm") }
}
