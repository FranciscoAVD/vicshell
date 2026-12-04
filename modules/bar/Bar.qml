import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.bar.components

PanelWindow {
    anchors {
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    margins {
        left: Look.spacing.md
        right: Look.spacing.md
        bottom: Look.spacing.md
    }

    implicitHeight: 42

    Box {
        anchors.fill: parent
        padding: Look.spacing.xl
        border.width: Look.borderWidth
        border.color: Theme.activePalette.primary

        FlexRow {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.spacing.lg

            Icon {
                icon: Icons.arch
                size: "lg"
                color: Theme.activePalette.primary
            }
            Workspaces {}
        }

        // Anchored rather than in a FlexRow so it stays centred on the
        // bar regardless of how wide Workspaces gets.
        Clock {
            anchors.centerIn: parent
        }

        FlexRow {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.spacing.lg

            PaletteSwitcher {}
            FontSwitcher {}
        }
    }
}
