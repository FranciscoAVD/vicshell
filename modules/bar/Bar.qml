import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.bar.components

PanelWindow {
    id: bar

    signal openSettings()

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
        id: barBox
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

        // Anchored rather than in the side FlexRows so it stays centred on
        // the bar regardless of how wide Workspaces gets.
        FlexRow {
            anchors.centerIn: parent
            gap: Look.spacing.lg

            Clock {}
            ClockIcons {
                onCalendarClicked: bar.togglePopup(calendar)
                onThemeClicked: bar.togglePopup(themePopup)
            }
        }

        FlexRow {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.spacing.lg

            IconButton {
                icon: Icons.gear
                onClicked: bar.openSettings()
            }
        }
    }

    // Only one bar popup open at a time.
    function togglePopup(popup) {
        for (const p of [calendar, themePopup])
            if (p !== popup) p.visible = false
        popup.toggle()
    }

    // Anchored to the bar (not the buttons) so they open just above the
    // bar's top edge, centred on the bar.
    Calendar {
        id: calendar
        anchorItem: barBox
    }
    ThemePopup {
        id: themePopup
        anchorItem: barBox
    }
}
