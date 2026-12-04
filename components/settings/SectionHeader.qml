import QtQuick
import qs.components
import qs.config

// Small accent-coloured icon + title heading a group of settings.
FlexRow {
    id: root

    property string icon
    property string title

    gap: Look.iconSpacing

    Icon { icon: root.icon; color: Theme.activePalette.accent }
    StyledText { text: root.title; size: "sm"; color: Theme.activePalette.accent }
}
