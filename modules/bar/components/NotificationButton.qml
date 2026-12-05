import QtQuick
import qs.components
import qs.config

// Bar button for the notification center: a bell (crossed out under
// do-not-disturb) with the number of notifications in a badge.
IconButton {
    id: root

    icon: NotificationStore.dnd ? Icons.bellOff : Icons.bell

    Rectangle {
        visible: NotificationStore.count > 0
        // Top-right corner, overlapping the bell
        x: parent.width - width / 2 - 2
        y: -height / 3
        width: Math.max(height, count.implicitWidth + Look.spacing.sm * 2)
        height: count.implicitHeight
        radius: height / 2
        color: Theme.activePalette.primary

        StyledText {
            id: count
            anchors.centerIn: parent
            font.pointSize: 7
            font.bold: true
            color: Theme.activePalette.primaryForeground
            text: NotificationStore.count > 99 ? "99+" : NotificationStore.count
        }
    }
}
