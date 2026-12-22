import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.login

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

    // Submit `text` from the field: a new attempt with the password, or the
    // answer to greetd's further prompt.
    function submit(response) {
        if (busy || picker.user === "") return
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
        if (shake) card.shake()
        card.focusField()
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
                    card.focusField()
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

    Backdrop { anchors.fill: parent }

    // Clicks anywhere go back to the field.
    MouseArea { anchors.fill: parent; onClicked: card.focusField() }

    Item {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.preview ? Qt.quit() : card.clear()
        Keys.onLeftPressed: picker.cycle(-1)
        Keys.onRightPressed: picker.cycle(1)

        Clock {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: parent.height * 0.12
        }

        PasswordCard {
            id: card
            anchors.centerIn: parent
            anchors.verticalCenterOffset: parent.height * 0.08

            prompt: root.prompt
            echo: root.echo
            error: root.error
            info: root.info
            busy: root.busy
            awaiting: root.awaiting
            ready: picker.user !== ""
            onSubmitted: text => root.submit(text)
            onEdited: root.error = ""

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
                    card.clear()
                    root.reset()
                    card.focusField()
                }
            }
            StyledText {
                visible: picker.users.length === 0
                Layout.fillWidth: true
                horizontalAlignment: Text.AlignHCenter
                color: Theme.activePalette.destructive
                text: "No users to log in as"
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
