import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.login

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

    Repeater {
        model: root.users

        delegate: MouseArea {
            id: item
            required property var modelData

            implicitWidth: avatar.implicitWidth
            implicitHeight: avatar.implicitHeight
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.pick(modelData.name)

            Avatar {
                id: avatar
                anchors.horizontalCenter: parent.horizontalCenter
                name: item.modelData.displayName
                selected: item.modelData.name === root.user
                hovered: item.containsMouse
            }
        }
    }
}
