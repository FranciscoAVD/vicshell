import QtQuick
import QtQuick.Layouts
import qs.config

// Thin line in the palette's border colour that fills its layout's width
// (or height, with vertical). Used between groups of settings.
Rectangle {
    property bool vertical: false

    Layout.fillWidth: !vertical
    Layout.fillHeight: vertical
    implicitWidth: vertical ? Look.borderWidthThin : 0
    implicitHeight: vertical ? 0 : Look.borderWidthThin
    color: Theme.activePalette.border
}
