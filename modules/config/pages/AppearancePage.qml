import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config

FlexRow {
    gap: Look.spacing.xl

    PaletteChoice { Layout.alignment: Qt.AlignTop }
    FontChoice { Layout.alignment: Qt.AlignTop }
}
