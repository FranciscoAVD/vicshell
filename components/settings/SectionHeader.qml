import QtQuick
import qs.components
import qs.config

// Small secondary-coloured icon + title heading a group of settings.
FlexRow {
    id: root

    property string icon
    property string title

    gap: Look.gap.icon

    Icon { icon: root.icon; color: Theme.activePalette.secondary }
    StyledText { text: root.title; size: "sm"; color: Theme.activePalette.secondary }
}
