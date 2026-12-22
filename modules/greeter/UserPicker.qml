import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// The login screen's users: everyone in /etc/passwd with a UID of
// 1000–59999 and a login shell (not nologin or false), each a round avatar
// with their initials and name. Click one to pick it, or use Left/Right.
FlexRow {
    id: root

    // The picked username; "" until /etc/passwd is read.
    property string user: ""
    // Username to pick first if there's such a user, e.g. the last to log in.
    property string preferred: ""

    // [{ name, displayName }] in /etc/passwd order.
    property var users: []

    signal picked(string user)

    gap: Look.gap.section

    FileView {
        path: "/etc/passwd"
        blockLoading: true
        onLoaded: root.users = root.parse(text())
        onLoadFailed: error => console.warn("UserPicker: couldn't read /etc/passwd:", FileViewError.toString(error))
    }

    function parse(passwd) {
        return passwd.split("\n").map(line => line.split(":")).filter(f => {
            const uid = Number(f[2])
            return f.length >= 7 && uid >= 1000 && uid < 60000 && !/(nologin|false)$/.test(f[6])
        }).map(f => ({ name: f[0], displayName: f[4].split(",")[0] || f[0] }))
    }

    // Pick the preferred user, or the first, once both are known.
    onUsersChanged: pickDefault()
    onPreferredChanged: pickDefault()
    function pickDefault() {
        if (users.length === 0) return
        const want = users.find(u => u.name === preferred) ?? users[0]
        if (want.name !== user) pick(want.name)
    }

    function pick(name) {
        user = name
        picked(name)
    }

    // step: +1 for the next user, -1 for the previous; wraps around.
    function cycle(step) {
        if (users.length < 2) return
        const i = users.findIndex(u => u.name === user)
        pick(users[Theme.wrap(i + step, users.length)].name)
    }

    function initials(name) {
        const words = name.trim().split(/\s+/)
        return (words.length > 1 ? words[0][0] + words[words.length - 1][0] : name.slice(0, 2)).toUpperCase()
    }

    Repeater {
        model: root.users

        delegate: MouseArea {
            id: item
            required property var modelData
            readonly property bool selected: modelData.name === root.user

            implicitWidth: Math.max(avatar.width, label.implicitWidth)
            implicitHeight: column.implicitHeight
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pick(modelData.name)

            FlexColumn {
                id: column
                anchors.horizontalCenter: parent.horizontalCenter
                gap: Look.gap.items

                Rectangle {
                    id: avatar
                    Layout.alignment: Qt.AlignHCenter
                    width: Look.px(72)
                    height: width
                    radius: width / 2
                    color: item.selected ? Theme.activePalette.primary : Theme.activePalette.muted
                    border.width: Look.borderWidth
                    border.color: item.selected || item.containsMouse
                        ? Theme.activePalette.ring : Theme.activePalette.border
                    opacity: item.selected || item.containsMouse ? 1 : 0.7

                    StyledText {
                        anchors.centerIn: parent
                        size: "xl"
                        font.bold: true
                        color: item.selected ? Theme.activePalette.primaryForeground : Theme.activePalette.mutedForeground
                        text: root.initials(item.modelData.displayName)
                    }
                }
                StyledText {
                    id: label
                    Layout.alignment: Qt.AlignHCenter
                    font.bold: item.selected
                    color: item.selected ? Theme.activePalette.foreground : Theme.activePalette.mutedForeground
                    text: item.modelData.displayName
                }
            }
        }
    }
}
