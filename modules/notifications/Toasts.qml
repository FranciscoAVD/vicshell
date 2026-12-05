import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.components
import qs.config

// New notifications as cards in the top-right corner, newest on top. Each
// leaves after its timeout (5s by default, paused while hovered; critical
// ones stay) but stays in the notification center until dismissed.
PanelWindow {
    id: root

    // At most this many on screen; older ones wait in the center.
    readonly property int maxToasts: 5
    readonly property var shown: NotificationStore.toasts.slice(-maxToasts).reverse()

    visible: shown.length > 0
    anchors { top: true; right: true }
    // Zone 0: placed beside the bar's reserved space, not under it, and
    // reserves nothing itself.
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vicshell-notifications"
    margins {
        top: HyprConfig.gapsOut.top
        right: HyprConfig.gapsOut.right
    }
    color: "transparent"
    implicitWidth: column.implicitWidth
    implicitHeight: column.implicitHeight

    FlexColumn {
        id: column
        gap: Look.gap.items

        Repeater {
            model: root.shown

            NotificationCard {
                id: card
                required property var modelData

                notification: modelData
                compact: true

                Timer {
                    readonly property real timeout: card.notification.expireTimeout > 0
                        ? card.notification.expireTimeout : 5000
                    running: !card.critical && !card.containsMouse
                    interval: timeout
                    onTriggered: NotificationStore.hideToast(card.notification)
                }
            }
        }
    }
}
