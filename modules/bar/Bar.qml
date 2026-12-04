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

    implicitHeight: 38

    Box {
        anchors.fill: parent
        padding: Look.spacing.md

        FlexRow {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.spacing.lg

            Icon {
                icon: Icons.arch
                size: "lg"
                color: Theme.activePalette.accent
            }
            Workspaces {}
        }

        // Anchored rather than in a FlexRow so it stays centred on the
        // bar regardless of how wide Workspaces gets.
        PaletteSwitcher {
            anchors.centerIn: parent
        }

        FontSwitcher {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
