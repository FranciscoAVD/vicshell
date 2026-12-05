import QtQuick
import qs.components
import qs.config

// Group of icon buttons shown before the date and clock; a column on a
// vertical bar.
FlexStack {
    signal calendarClicked()

    gap: Look.gap.items

    IconButton {
        icon: Icons.calendar
        onClicked: calendarClicked()
    }
}
