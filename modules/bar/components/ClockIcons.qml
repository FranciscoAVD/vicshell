import QtQuick
import qs.components
import qs.config

// Group of icon buttons shown next to the clock.
FlexRow {
    signal calendarClicked()

    gap: Look.gap.items

    IconButton {
        icon: Icons.calendar
        onClicked: calendarClicked()
    }
}
