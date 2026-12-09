import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config

// The prompt for a password or passphrase, shared by the polkit agent
// (PolkitPrompt) and GPG's pinentry (Pinentry): a box over the focused
// screen, which it dims and takes the keyboard from. Enter submits, Esc
// cancels; clicks outside do nothing, so a stray click doesn't cancel.
//
// Modes: "password" asks for a response (with `repeat`, twice, for a new
// passphrase), "confirm" asks yes or no, "message" just shows `message`.
// Put extra rows (e.g. a user picker) inside it: they go above the field.
PanelWindow {
    id: root

    property string mode: "password"
    property string title: "Authentication required"
    property string message: ""
    // Small muted line under the message, e.g. who authenticates.
    property string detail: ""
    property string prompt: "Password"
    // Show what's typed (some prompts aren't secret).
    property bool echo: false
    // Ask twice and check they match (new passphrases).
    property bool repeat: false
    property string repeatError: "Passphrases don't match"
    // In red under the field, e.g. a rejected password; cleared on typing.
    property string error: ""
    // In muted text under the field, e.g. a fingerprint hint.
    property string info: ""
    // Waiting on the answer: the buttons are disabled.
    property bool busy: false
    property string okText: mode === "password" ? "Authenticate" : "OK"
    property string cancelText: "Cancel"

    default property alias rows: extra.data

    signal submitted(string response)
    signal cancelled()

    // Clear the field and focus it, for another try.
    function reset() {
        field.clear()
        again.clear()
        field.focusInput()
    }

    function submit() {
        if (busy) return
        if (mode !== "password") { submitted(""); return }
        if (repeat && field.text !== again.text) {
            mismatch = true
            again.clear()
            again.focusInput()
            return
        }
        const response = field.text
        field.clear()
        again.clear()
        submitted(response)
    }
    property bool mismatch: false

    // The monitor with the focused workspace.
    screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "vicshell-auth"
    // Dim everything else: this needs an answer before going on.
    color: Qt.rgba(0, 0, 0, 0.4)

    MouseArea { anchors.fill: parent }

    Box {
        anchors.centerIn: parent
        width: Look.px(420)
        height: column.implicitHeight + padding * 2
        color: Theme.surface(Theme.activePalette.popover)
        border.width: Look.borderWidth
        border.color: Theme.activePalette.border

        // Esc and Enter from anywhere in the box, not only the field.
        focus: true
        Keys.onEscapePressed: root.cancelled()
        Keys.onReturnPressed: root.submit()
        Keys.onEnterPressed: root.submit()

        FlexColumn {
            id: column
            width: parent.width
            gap: Look.gap.group

            FlexRow {
                gap: Look.gap.icon
                Icon {
                    icon: Icons.lock
                    size: "lg"
                    color: Theme.activePalette.primary
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    size: "lg"
                    font.bold: true
                    text: root.title
                }
            }

            StyledText {
                visible: text !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: root.message
            }
            StyledText {
                visible: text !== ""
                Layout.fillWidth: true
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: root.detail
            }

            FlexColumn {
                id: extra
                visible: children.length > 0
                Layout.fillWidth: true
                gap: Look.gap.group
            }

            TextField {
                id: field
                visible: root.mode === "password"
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: root.prompt
                echoMode: root.echo ? TextInput.Normal : TextInput.Password
                invalid: root.error !== ""
                onTextChanged: if (text !== "") root.error = ""
                onAccepted: root.repeat ? again.focusInput() : root.submit()
                Component.onCompleted: if (visible) focusInput()
            }
            TextField {
                id: again
                visible: root.mode === "password" && root.repeat
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: "Repeat"
                echoMode: field.echoMode
                invalid: root.mismatch
                onTextChanged: if (text !== "") root.mismatch = false
                onAccepted: root.submit()
            }

            StyledText {
                readonly property string text_: root.mismatch ? root.repeatError : root.error
                visible: text !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: text_ !== "" ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                text: text_ || root.info
            }

            FlexRow {
                Layout.alignment: Qt.AlignRight
                gap: Look.gap.items
                Button {
                    visible: root.mode !== "message"
                    text: root.cancelText
                    onClicked: root.cancelled()
                }
                Button {
                    variant: "primary"
                    text: root.busy ? "Checking…" : root.okText
                    enabled: !root.busy
                    onClicked: root.submit()
                }
            }
        }
    }
}
