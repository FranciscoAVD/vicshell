import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Quick theme picker: same palette/font lists as the config window's
// Appearance page.
BarPopup {
    id: root

    // qs ipc -c vicshell call themePopup toggle
    IpcHandler {
        target: "themePopup"
        function toggle(): void { root.toggle() }
    }

    FlexRow {
        gap: Look.spacing.xl

        PaletteChoice { Layout.alignment: Qt.AlignTop }
        FontChoice { Layout.alignment: Qt.AlignTop }
    }
}
