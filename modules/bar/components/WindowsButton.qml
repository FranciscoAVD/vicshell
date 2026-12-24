import QtQuick
import Quickshell
import qs.components
import qs.config

// The open apps on the bar: an icon for each, underlined while one of its
// windows has the focus. Clicking one goes to its window; with several, or
// a right click, it opens the popup to pick one.
FlexStack {
    id: root

    // The app (its id) the popup is for, on clicked().
    property var subject: null
    signal clicked()

    vertical: ["left", "right"].includes(Settings.bar.position)
    gap: Look.gap.group

    Repeater {
        // By id, so the icons stay put as windows come and go.
        model: ScriptModel { values: Windows.apps.map(a => a.id) }

        MouseArea {
            id: button
            required property string modelData
            readonly property var app: Windows.app(modelData)
            readonly property var windows: app?.windows ?? []

            implicitWidth: Look.px(18)
            implicitHeight: Look.px(18)
            cursorShape: Qt.PointingHandCursor
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (windows.length === 1 && mouse?.button !== Qt.RightButton) { Windows.focus(windows[0]); return }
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
                anchors.fill: parent
                source: button.app?.icon ?? ""
            }
            Icon {
                anchors.centerIn: parent
                visible: !button.app?.icon
                icon: Icons.window
            }
            Rectangle {
                visible: button.windows.some(w => w.activated)
                anchors { horizontalCenter: parent.horizontalCenter; top: parent.bottom; topMargin: Look.px(3) }
                width: Look.px(12)
                height: Look.px(2)
                radius: height / 2
                color: Theme.activePalette.primary
            }
        }
    }
}
