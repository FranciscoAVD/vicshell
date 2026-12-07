import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config
import qs.modules.notifications

// Popup from the bar's bell: every kept notification, newest first, with
// do-not-disturb and clear-all.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // qs ipc -c vicshell call notifications <function>
    IpcHandler {
        target: "notifications"
        function toggle(): void { root.toggle() }
        function clear(): void { NotificationStore.clearAll() }
        function toggleDnd(): bool {
            const on = !Settings.notifications.doNotDisturb
            Settings.notifications.doNotDisturb = on
            // With the center open its switch shows the change; otherwise say so.
            if (!root.visible)
                NotificationStore.status(on ? "Do not disturb on" : "Do not disturb off",
                                         on ? "Notifications won't pop up" : "Notifications will pop up again",
                                         on ? "notifications-disabled" : "preferences-system-notifications")
            return on
        }
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: title and clear-all, then the do-not-disturb switch
        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            StyledText {
                Layout.fillWidth: true
                font.bold: true
                text: "Notifications"
            }
            MouseArea {
                id: clear
                visible: NotificationStore.count > 0
                implicitWidth: clearLabel.implicitWidth
                implicitHeight: clearLabel.implicitHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: NotificationStore.clearAll()

                StyledText {
                    id: clearLabel
                    size: "sm"
                    font.underline: clear.containsMouse
                    color: Theme.activePalette.mutedForeground
                    text: "Clear all"
                }
            }
        }

        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            StyledText { Layout.fillWidth: true; text: "Do not disturb" }
            Toggle {
                checked: Settings.notifications.doNotDisturb
                onToggled: checked => Settings.notifications.doNotDisturb = checked
            }
        }

        Separator {}

        StyledText {
            visible: NotificationStore.count === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            color: Theme.activePalette.mutedForeground
            text: "No notifications"
        }

        // Scrolls once it's taller than 480px.
        Flickable {
            visible: NotificationStore.count > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(cards.implicitHeight, 480)
            contentHeight: cards.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            FlexColumn {
                id: cards
                width: parent.width
                gap: Look.gap.items

                Repeater {
                    // Keeps existing cards when notifications come and go.
                    model: ScriptModel { values: NotificationStore.list }

                    NotificationCard {
                        required property var modelData
                        notification: modelData
                        cardWidth: root.listWidth
                    }
                }
            }
        }
    }
}
