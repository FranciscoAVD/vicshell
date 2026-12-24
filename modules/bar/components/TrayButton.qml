import QtQuick
import qs.components
import qs.config

// The tray on the bar: each app's own icon, with a dot while it wants
// attention. Clicking one opens its menu in the tray popup, without going
// through the popup's list (which is for when the tray is in the drawer).
FlexStack {
    id: root

    // The app the popup is for, on clicked().
    property var subject: null
    signal clicked()

    vertical: ["left", "right"].includes(Settings.bar.position)
    gap: Look.gap.group

    Repeater {
        model: Tray.items

        MouseArea {
            id: app
            required property var modelData

            implicitWidth: icon.implicitWidth
            implicitHeight: icon.implicitHeight
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: {
                if (!modelData.hasMenu) { modelData.activate(); return }
                root.subject = modelData
                root.clicked()
            }

            // Keyboard: Tab focuses it, Enter or Space clicks it.
            activeFocusOnTab: true
            Keys.onPressed: event => {
                if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                    clicked(null)
                    event.accepted = true
                }
            }
            FocusRing { cornerRadius: Look.radius.inline }

            AppIcon {
                id: icon
                source: app.modelData.icon
            }
            Rectangle {
                visible: Tray.needsAttention(app.modelData)
                anchors { right: parent.right; top: parent.top; margins: -Look.spacing.xs }
                width: Look.px(7)
                height: width
                radius: width / 2
                color: Theme.activePalette.primary
            }
        }
    }
}
