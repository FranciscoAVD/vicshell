import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pam
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.login

// The lock screen: Wayland's session lock (ext-session-lock), so Hyprland
// keeps every screen covered and takes all input until the lock is released
// with the right password, even if this shell dies. It looks like the login
// screen (modules/login): the wallpaper, the time, you and a password field,
// on every screen.
//
// Locks when Ui.locked is set: from IPC (qs ipc … call lock lock, which
// Super+L and hypridle use) or the power menu. Unlocks only on the right
// password; there's deliberately no unlock call.
//
// Each attempt is one PAM conversation (the "login" service, so the same
// checks and lockouts as logging in), started when the password is
// submitted and answered with it. A wrong password takes a moment to be
// refused: PAM waits ~2 s on purpose.
Scope {
    id: root

    // The field's placeholder: "Password", or PAM's further prompt.
    property string prompt: "Password"
    property bool echo: false
    property string error: ""
    property string info: ""
    property bool busy: false
    // The password to answer PAM's first prompt with, until it asks.
    property var pending: null
    // PAM asked something further (a second factor) and waits on the field.
    property bool awaiting: false

    readonly property string user: Quickshell.env("USER")
    // The PAM service checking the password: /etc/pam.d/login, as logging in.
    property string pamConfig: "login"
    property string pamConfigDirectory: "/etc/pam.d"

    // Your name as /etc/passwd has it (GECOS), else your username.
    property string displayName: user
    FileView {
        path: "/etc/passwd"
        onLoaded: {
            const line = text().split("\n").find(l => l.startsWith(root.user + ":"))
            const gecos = line?.split(":")[4]?.split(",")[0]
            if (gecos) root.displayName = gecos
        }
    }

    function submit(response) {
        if (busy) return
        error = ""
        info = ""
        busy = true
        if (awaiting) {
            awaiting = false
            pam.respond(response)
            return
        }
        pending = response
        if (pam.active) pam.abort()
        if (!pam.start()) fail("Couldn't check the password, try again", false)
    }

    // Back to the start for another try, showing `message`.
    function fail(message, shake = true) {
        pending = null
        awaiting = false
        busy = false
        prompt = "Password"
        echo = false
        error = message
        if (shake) shook()
        focusField()
    }
    signal shook()
    signal focusField()

    // A fresh screen each time it locks.
    function reset() {
        if (pam.active) pam.abort()
        pending = null
        awaiting = false
        busy = false
        prompt = "Password"
        echo = false
        error = ""
        info = ""
    }

    Connections {
        target: Ui
        function onLockedChanged() { if (Ui.locked) root.reset() }
    }

    PamContext {
        id: pam
        config: root.pamConfig
        configDirectory: root.pamConfigDirectory
        user: root.user

        onPamMessage: {
            if (responseRequired) {
                if (root.pending !== null) {
                    // PAM's first prompt: the password already typed.
                    const response = root.pending
                    root.pending = null
                    respond(response)
                } else {
                    // Something further: ask in the field.
                    root.prompt = message.replace(/:\s*$/, "") || "Password"
                    root.echo = responseVisible
                    root.awaiting = true
                    root.busy = false
                    root.focusField()
                }
            } else if (messageIsError) {
                // PAM's own words, e.g. "The account is locked…": readable.
                root.error = message
            } else {
                root.info = message
            }
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.reset()
                Ui.locked = false
            } else if (result === PamResult.MaxTries) {
                root.fail(root.error || "Too many tries, wait a moment")
            } else {
                // Keep a PAM error already shown (a lockout says why).
                root.fail(root.error || "Wrong password")
            }
        }
        onError: error => {
            console.warn("Lock: PAM error:", PamError.toString(error))
            root.fail("Couldn't check the password, try again", false)
        }
    }

    WlSessionLock {
        locked: Ui.locked

        WlSessionLockSurface {
            id: surface
            color: Theme.activePalette.background

            Backdrop { anchors.fill: parent }

            // Clicks anywhere go back to the field.
            MouseArea { anchors.fill: parent; onClicked: card.focusField() }

            Item {
                anchors.fill: parent
                focus: true
                Keys.onEscapePressed: card.clear()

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
                    onSubmitted: text => root.submit(text)
                    onEdited: root.error = ""

                    Connections {
                        target: root
                        function onShook() { card.shake() }
                        function onFocusField() { card.focusField() }
                    }

                    Avatar {
                        Layout.alignment: Qt.AlignHCenter
                        name: root.displayName
                    }
                }
            }
        }
    }

    // qs ipc -p /usr/local/share/vicshell call lock <lock|isLocked>
    IpcHandler {
        target: "lock"
        function lock(): void { Ui.locked = true }
        function isLocked(): bool { return Ui.locked }
    }
}
