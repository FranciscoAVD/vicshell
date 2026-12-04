import QtQuick
import qs.components
import qs.config

// Group of icon buttons shown next to the clock.
FlexRow {
    signal calendarClicked()

    gap: Look.spacing.md

    IconButton {
        icon: Icons.calendar
        onClicked: calendarClicked()
    }
}
