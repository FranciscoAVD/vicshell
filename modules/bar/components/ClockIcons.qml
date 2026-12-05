import QtQuick
import qs.components
import qs.config

// Group of icon buttons shown next to the clock; a column on a vertical bar.
FlexStack {
    signal calendarClicked()

    gap: Look.gap.items

    IconButton {
        icon: Icons.calendar
        onClicked: calendarClicked()
    }
}
