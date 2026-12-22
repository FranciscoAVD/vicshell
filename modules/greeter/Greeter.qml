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
// Picking a user opens a greetd session for them; greetd's prompts (usually
// just "Password:") are answered from the field. Once greetd is ready, the
// session is launched and the greeter's Hyprland exits, which lets greetd
// start it.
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

    // greetd's current prompt.
    property string prompt: "Password"
    property bool echo: false
    // In red under the field, e.g. a wrong password; cleared on typing.
    property string error: ""
    // greetd's non-error messages, in muted text under the field.
    property string info: ""
    // Waiting on greetd: the field and button are disabled.
    property bool busy: false

    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "vicshell-greeter"
    color: Theme.activePalette.background

    // Sessions ---------------------------------------------------------------

    // Open a greetd session for the picked user, closing any other first.
    function begin() {
        error = ""
        info = ""
        prompt = "Password"
        if (preview || picker.user === "") return
        busy = true
        if (Greetd.state !== GreetdState.Inactive) Greetd.cancelSession()
        Greetd.createSession(picker.user)
    }

    function submit() {
        if (busy || picker.user === "") return
        const response = field.text
        field.clear()
        if (preview) {
            error = "Preview: greetd isn't running"
            return
        }
        busy = true
        Greetd.respond(response)
    }

    Connections {
        target: Greetd

        function onAuthMessage(message, isError, responseRequired, echoResponse) {
            if (responseRequired) {
                root.prompt = message.replace(/:\s*$/, "") || "Password"
                root.echo = echoResponse
                root.busy = false
                field.focusInput()
            } else if (isError) {
                root.error = message
            } else {
                root.info = message
            }
        }
        function onAuthFailure(message) {
            // Try again: greetd needs a new session for each attempt.
            const why = message || "Wrong password, try again"
            root.busy = false
            retry.start()
            root.error = why
        }
        function onError(message) {
            console.warn("Greeter: greetd error:", message)
            root.busy = false
            root.error = message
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
    // After a failure, a fresh session, keeping the error on screen.
    Timer {
        id: retry
        interval: 100
        onTriggered: {
            const why = root.error
            root.begin()
            root.error = why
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
    // Dim it a little, for the clock's sake.
    Rectangle { anchors.fill: parent; color: Qt.rgba(0, 0, 0, 0.25) }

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
                        root.begin()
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

                    FlexRow {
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
                        Button {
                            variant: "primary"
                            text: root.busy ? "Checking…" : "Log in"
                            enabled: !root.busy && picker.user !== ""
                            onClicked: root.submit()
                        }
                    }

                    StyledText {
                        visible: text !== ""
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        size: "sm"
                        color: root.error !== "" ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                        text: root.error || root.info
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
