import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Services.Notifications
import qs.components
import qs.config

// One notification: icon or image, app name and age, summary, body and
// action buttons. Clicking the card removes it, running the app's default
// action first if it has one. Used by the toasts and the notification center.
MouseArea {
    id: root

    required property var notification
    // Toasts clip long bodies; the center shows them in full.
    property bool compact: false
    property real cardWidth: Look.px(360)
    // Runs before a click removes the card, then calls done(). Toasts use it
    // to slide the card out first.
    property var beforeRemove: done => done()

    readonly property bool critical: notification.urgency === NotificationUrgency.Critical
    readonly property var defaultAction: notification.actions.find(a => a.identifier === "default") ?? null
    // Actions whose label is a single Nerd Font glyph (private use area),
    // like the alarm's snooze zzz, show as icon buttons beside the text;
    // the rest as text buttons underneath.
    function isIcon(action) {
        return action.text.length <= 2 && action.text.codePointAt(0) >= 0xE000
    }
    readonly property var iconButtons: notification.actions.filter(a => a.identifier !== "default" && isIcon(a))
    readonly property var buttons: notification.actions.filter(a => a.identifier !== "default" && !isIcon(a))

    implicitWidth: cardWidth
    implicitHeight: box.implicitHeight
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    onClicked: {
        const n = notification
        const action = defaultAction
        beforeRemove(() => {
            if (action) {
                action.invoke()
                // Invoking closes it, except for resident notifications.
                if (n.resident) n.dismiss()
            } else {
                n.dismiss()
            }
        })
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Box {
        id: box
        anchors.fill: parent
        color: Theme.surface(Theme.activePalette.popover)
        border.width: Look.borderWidth
        border.color: root.critical ? Theme.activePalette.destructive : Theme.activePalette.border
        implicitHeight: content.implicitHeight + padding * 2

        FlexColumn {
            id: content
            width: parent.width
            gap: Look.gap.items

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.group

                Image {
                    id: icon
                    Layout.alignment: Qt.AlignTop
                    Layout.preferredWidth: Look.px(32)
                    Layout.preferredHeight: Look.px(32)
                    visible: status === Image.Ready
                    source: NotificationStore.iconSource(root.notification)
                    sourceSize.width: 64
                    sourceSize.height: 64
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }

                FlexColumn {
                    // Fill what's left; a small preferred width stops the
                    // texts' unwrapped width from widening the card.
                    Layout.fillWidth: true
                    Layout.preferredWidth: 1
                    gap: Look.gap.label

                    FlexRow {
                        Layout.fillWidth: true
                        gap: Look.gap.items

                        StyledText {
                            Layout.fillWidth: true
                            Layout.preferredWidth: 1
                            elide: Text.ElideRight
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: root.notification.appName || "Notification"
                        }
                        StyledText {
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: NotificationStore.age(root.notification, clock.date.getTime())
                        }

                        // Icon actions, after the time: no border, a
                        // background on hover. Tight padding so the row
                        // keeps its height.
                        Repeater {
                            model: root.iconButtons

                            BoxIconButton {
                                required property var modelData
                                Layout.alignment: Qt.AlignVCenter
                                padding: Look.spacing.xs
                                icon: modelData.text
                                onClicked: modelData.invoke()
                            }
                        }
                    }
                    StyledText {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        font.bold: true
                        text: root.notification.summary
                    }
                    StyledText {
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        textFormat: Text.StyledText
                        maximumLineCount: root.compact ? 4 : 1000
                        elide: Text.ElideRight
                        color: Theme.activePalette.mutedForeground
                        text: root.notification.body
                    }
                }
            }

            Flow {
                Layout.fillWidth: true
                visible: root.buttons.length > 0
                spacing: Look.gap.items

                Repeater {
                    model: root.buttons

                    MouseArea {
                        id: button
                        required property var modelData

                        implicitWidth: label.implicitWidth + Look.padding.control * 2
                        implicitHeight: label.implicitHeight + Look.padding.control
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: modelData.invoke()
                        // Keyboard: Tab focuses it, Enter or Space clicks it.
                        activeFocusOnTab: true
                        Keys.onPressed: event => {
                            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key)) {
                                clicked(null)
                                event.accepted = true
                            }
                        }
                        FocusRing {}

                        Rectangle {
                            anchors.fill: parent
                            radius: Look.radius.control
                            color: button.containsMouse ? Theme.activePalette.accent : "transparent"
                            border.width: Look.borderWidth
                            border.color: Theme.activePalette.input
                        }
                        StyledText {
                            id: label
                            anchors.centerIn: parent
                            size: "sm"
                            text: button.modelData.text
                        }
                    }
                }
            }
        }
    }
}
