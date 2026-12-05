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

    Layout.fillWidth: true
    gap: Look.gap.group

    SectionHeader { icon: root.icon; title: root.title }
    FlexColumn {
        id: body
        Layout.fillWidth: true
        gap: Look.gap.group
    }
}
