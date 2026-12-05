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
        left: Look.screenMargin
        right: Look.screenMargin
        bottom: Look.screenMargin
    }

    implicitHeight: 42

    Box {
        id: barBox
        anchors.fill: parent
        border.width: Look.borderWidth
        border.color: Theme.activePalette.primary

        FlexRow {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.gap.group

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
            gap: Look.gap.group

            CurrentDate {}
            Clock {}
            ClockIcons {
                onCalendarClicked: bar.togglePopup(calendar)
            }
        }

        FlexRow {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            gap: Look.gap.group

            IconButton {
                icon: Icons.gear
                onClicked: bar.openSettings()
            }
        }
    }

    // Only one bar popup open at a time.
    function togglePopup(popup) {
        for (const p of [calendar])
            if (p !== popup) p.visible = false
        popup.toggle()
    }

    // Anchored to the bar (not the button) so it opens just above the
    // bar's top edge, centred on the bar.
    Calendar {
        id: calendar
        anchorItem: barBox
    }
}
