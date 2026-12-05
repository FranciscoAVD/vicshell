import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// A titled group of settings: a SectionHeader, then the rows (this item's
// children, usually SettingRows). Pages stack groups with Look.gap.section
// and a Separator between them.
FlexColumn {
    id: root

    property string icon
    property string title
    default property alias rows: body.content
    // A switch in the heading's row, for groups turned on and off as a whole.
    property bool switchable: false
    property bool checked: false
    signal toggled(bool checked)

    Layout.fillWidth: true
    gap: Look.gap.group

    SectionHeader {
        icon: root.icon
        title: root.title
        switchable: root.switchable
        checked: root.checked
        onToggled: checked => root.toggled(checked)
    }
    FlexColumn {
        id: body
        // A group with only the heading's switch has no rows.
        visible: implicitHeight > 0
        Layout.fillWidth: true
        gap: Look.gap.group
    }
}
