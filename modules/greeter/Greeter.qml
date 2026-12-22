import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.components
import qs.config

// The login screen, run by greetd (see greeter.qml and
// scripts/install-greeter): the time, the users, a password field and the
// power buttons, over the wallpaper. Logging in starts Hyprland.
//
// Each attempt is one greetd session, opened when the password is
// submitted: greetd's password prompt is answered with it, and a wrong
// password ends that session (the next attempt opens a new one). Nothing is
// left open while typing, so nothing has to be cancelled midway. Further
// prompts (a second factor) are asked in the field. Once greetd is ready,
// the session is launched and the greeter's Hyprland exits, which lets
// greetd start it.
//
// A wrong password takes a moment to be refused: PAM waits ~2 s on purpose.
//
// Without greetd (qs -p greeter.qml in a normal session) it's a preview:
// every password is wrong, and Esc quits.
PanelWindow {
    id: root

    readonly property bool preview: !Greetd.available
    // What the session runs, and the environment it starts with.
    readonly property var sessionCommand: ["start-hyprland"]
    readonly property var sessionEnv: ["XDG_SESSION_TYPE=wayland", "XDG_SESSION_DESKTOP=Hyprland", "XDG_CURRENT_DESKTOP=Hyprland"]
    // The last user to log in, written by the greeter (greetd's user can
    // write there; the install script makes the folder).
    readonly property string lastUserPath:
        (Quickshell.env("VICSHELL_GREETER_CACHE") || "/var/cache/vicshell-greeter") + "/last-user"

    // The field's placeholder: "Password", or greetd's further prompt.
    property string prompt: "Password"
    property bool echo: false
    // In red under the field, e.g. a wrong password; cleared on typing.
    property string error: ""
    // greetd's non-error messages, in muted text under the field.
    property string info: ""
    // An attempt is under way: the field is disabled.
    property bool busy: false
    // The password to answer greetd's first prompt with, until it asks.
    property var pending: null
    // greetd asked something further (a second factor) and waits on the field.
    property bool awaiting: false

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "vicshell-greeter"
    color: Theme.activePalette.background

    // Sessions ---------------------------------------------------------------

    // Submit the field (or `text`): a new attempt with the password, or the
    // answer to greetd's further prompt.
    function submit(text) {
        if (busy || picker.user === "") return
        const response = text ?? field.text
        field.clear()
        error = ""
        info = ""
        if (preview) {
            fail("Preview: greetd isn't running")
            return
        }
        busy = true
        if (awaiting) {
            awaiting = false
            Greetd.respond(response)
            return
        }
        pending = response
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
        Greetd.createSession(picker.user)
    }

    // Back to the start for another try, showing `message` (and shaking on
    // a wrong password).
    function fail(message, shake = true) {
        pending = null
        awaiting = false
        busy = false
        prompt = "Password"
        echo = false
        error = message
        if (shake) shaker.restart()
        field.focusInput()
    }

    // A new user picked: drop any attempt in progress for the last one.
    function reset() {
        if (!preview && Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
        pending = null
        awaiting = false
        busy = false
        prompt = "Password"
        echo = false
        error = ""
        info = ""
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (responseRequired) {
                if (root.pending !== null) {
                    // greetd's first prompt: the password already typed.
                    const response = root.pending
                    root.pending = null
                    Greetd.respond(response)
                } else {
                    // Something further: ask in the field.
                    root.prompt = message.replace(/:\s*$/, "") || "Password"
                    root.echo = echoResponse
                    root.awaiting = true
                    root.busy = false
                    field.focusInput()
                }
            } else if (isError) {
                // PAM's own words, e.g. "The account is locked…": readable.
                root.error = message
            } else {
                root.info = message
            }
        }
        // greetd's description is PAM's code (pam_authenticate: AUTH_ERR),
        // not for people. The session is over; the next try opens another.
        function onAuthFailure(message) {
            console.info("Greeter: login refused:", message)
            // Keep a PAM error already shown (a lockout says why).
            root.fail(root.error || "Wrong password", true)
        }
        function onError(message) {
            console.warn("Greeter: greetd error:", message)
            if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
            root.fail("Couldn't log in, try again", false)
        }
        function onReadyToLaunch() {
            Greetd.launch(root.sessionCommand, root.sessionEnv, false)
        }
        function onLaunched() {
            lastUser.setText(picker.user + "\n")
            // greetd starts the session once the greeter (this Hyprland) exits.
            Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"])
        }
    }

    FileView {
        id: lastUser
        path: root.lastUserPath
        blockLoading: true
        printErrors: false
        onLoaded: picker.preferred = text().trim()
    }

    // Layout ----------------------------------------------------------------

    // Its own wallpaper rather than Background's, so the preview, over
    // other windows, looks the same.
    Image {
        anchors.fill: parent
        source: Theme.wallpaperUrl(Theme.activePalette)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        sourceSize.width: root.width
        sourceSize.height: root.height
    }
    // Dim it into the palette's background colour (so it suits light themes
    // too), for the clock's and the card's sake.
    Rectangle {
        anchors.fill: parent
        color: Theme.activePalette.background
        opacity: 0.9
    }

    // Clicks anywhere go back to the field.
    MouseArea { anchors.fill: parent; onClicked: field.focusInput() }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.preview ? Qt.quit() : field.clear()
        Keys.onLeftPressed: picker.cycle(-1)
        Keys.onRightPressed: picker.cycle(1)

        SystemClock {
            id: clock
            precision: SystemClock.Minutes
        }

        FlexColumn {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.12
            gap: Look.gap.items

            StyledText {
                Layout.alignment: Qt.AlignHCenter
                font.pointSize: Look.px(72)
                font.bold: true
                text: Qt.formatDateTime(clock.date, Settings.clock.use24h ? "HH:mm" : "h:mm AP")
            }
            StyledText {
                Layout.alignment: Qt.AlignHCenter
                size: "xl"
                text: Qt.formatDateTime(clock.date, Settings.clock.dateFormat)
            }
        }

        Box {
            anchors.centerIn: parent
            anchors.verticalCenterOffset: parent.height * 0.08
            width: Look.px(420)
            height: column.implicitHeight + padding * 2
            color: Theme.surface(Theme.activePalette.popover)
            border.width: Look.borderWidth
            border.color: Theme.activePalette.border

            // A short shake on a wrong password.
            transform: Translate { id: shake }
            SequentialAnimation {
                id: shaker
                loops: 1
                NumberAnimation { target: shake; property: "x"; to: Look.px(-10); duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: Look.px(10); duration: 70 }
                NumberAnimation { target: shake; property: "x"; to: Look.px(-6); duration: 60 }
                NumberAnimation { target: shake; property: "x"; to: Look.px(4); duration: 50 }
                NumberAnimation { target: shake; property: "x"; to: 0; duration: 40 }
            }

            FlexColumn {
                id: column
                width: parent.width
                gap: Look.gap.section

                StyledText {
                    visible: root.preview
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: "Preview: greetd isn't running. Esc quits."
                }

                UserPicker {
                    id: picker
                    Layout.alignment: Qt.AlignHCenter
                    onPicked: {
                        field.clear()
                        root.reset()
                        field.focusInput()
                    }
                }
                StyledText {
                    visible: picker.users.length === 0
                    Layout.fillWidth: true
                    horizontalAlignment: Text.AlignHCenter
                    color: Theme.activePalette.destructive
                    text: "No users to log in as"
                }

                FlexColumn {
                    Layout.fillWidth: true
                    gap: Look.gap.items

                    TextField {
                        id: field
                        Layout.fillWidth: true
                        fieldWidth: 0
                        enabled: !root.busy && picker.user !== ""
                        placeholder: root.prompt
                        echoMode: root.echo ? TextInput.Normal : TextInput.Password
                        invalid: root.error !== ""
                        onTextChanged: if (text !== "") root.error = ""
                        onAccepted: root.submit()
                        Component.onCompleted: focusInput()
                    }

                    StyledText {
                        visible: text !== ""
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        size: "sm"
                        color: root.error !== "" ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                        // "Checking…" right away on submit, as PAM can take a
                        // few seconds; greetd's further question while it
                        // waits on one (the field's placeholder hides when
                        // focused).
                        text: root.error || (root.busy ? "Checking…" : root.awaiting ? root.prompt : root.info)
                    }
                }
            }
        }

        FlexRow {
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Look.padding.surface * 2
            gap: Look.gap.section

            Repeater {
                model: [
                    { label: "Suspend", icon: Icons.sleep, command: ["systemctl", "suspend"] },
                    { label: "Restart", icon: Icons.restart, command: ["systemctl", "reboot"] },
                    { label: "Shut down", icon: Icons.power, command: ["systemctl", "poweroff"] },
                ]

                delegate: Button {
                    required property var modelData
                    variant: "ghost"
                    size: "lg"
                    icon: modelData.icon
                    text: modelData.label
                    onClicked: {
                        if (root.preview) console.info("Greeter preview:", modelData.command.join(" "))
                        else Quickshell.execDetached(modelData.command)
                    }
                }
            }
        }
    }
}
