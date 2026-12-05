import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// Small secondary-coloured icon + title heading a group of settings, with
// an optional switch at the end of the row (switchable) for groups that
// turn something on and off as a whole.
FlexRow {
    id: root

    property string icon
    property string title
    property bool switchable: false
    property bool checked: false
    signal toggled(bool checked)

    Layout.fillWidth: true
    gap: Look.gap.icon

    Icon { icon: root.icon; color: Theme.activePalette.secondary }
    StyledText {
        Layout.fillWidth: true
        text: root.title
        size: "sm"
        color: Theme.activePalette.secondary
    }
    Toggle {
        visible: root.switchable
        checked: root.checked
        onToggled: checked => root.toggled(checked)
    }
}
