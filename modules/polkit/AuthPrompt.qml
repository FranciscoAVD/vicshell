import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import Quickshell.Wayland
import qs.components
import qs.components.settings
import qs.config

// Polkit authentication agent: when an app asks for an administrator's
// password (pkexec, system settings, installing updates, mounting a
// drive), a prompt over the focused screen asks for it. Enter
// authenticates, Esc cancels. vicshell is the session's only agent.
//
// sudo in a terminal doesn't go through polkit: it asks in the terminal.
Scope {
    id: root

    PolkitAgent { id: agent }

    LazyLoader {
        active: agent.isActive && agent.flow !== null

        PanelWindow {
            id: window

            // Null for a moment while the window closes (the agent drops the
            // request first), hence the ?. below.
            readonly property AuthFlow flow: agent.flow
            readonly property var identities: flow?.identities ?? []
            // Set when a password is rejected; cleared on typing.
            property bool wrong: false
            readonly property bool busy: !flow?.isResponseRequired

            function submit() {
                if (busy) return
                flow?.submit(password.text)
                password.clear()
            }
            function cancel() { flow?.cancelAuthenticationRequest() }

            Connections {
                target: window.flow
                function onAuthenticationFailed() { window.wrong = true }
                function onIsResponseRequiredChanged() { if (window.flow?.isResponseRequired) password.focusInput() }
            }

            // The monitor with the focused workspace.
            screen: Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
            WlrLayershell.namespace: "vicshell-auth"
            // Dim everything else: this needs an answer before going on.
            color: Qt.rgba(0, 0, 0, 0.4)

            // Clicks outside the box do nothing, so a stray click doesn't
            // cancel the request.
            MouseArea { anchors.fill: parent }

            Box {
                anchors.centerIn: parent
                width: Look.px(420)
                height: column.implicitHeight + padding * 2
                color: Theme.surface(Theme.activePalette.popover)
                border.width: Look.borderWidth
                border.color: Theme.activePalette.border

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
                            size: "lg"
                            font.bold: true
                            text: "Authentication required"
                        }
                    }

                    // What's asking, from the app's polkit action
                    StyledText {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: window.flow?.message ?? ""
                    }

                    // Who authenticates: a picker when several users can
                    // (e.g. everyone in wheel), otherwise just named.
                    SettingRow {
                        visible: window.identities.length > 1
                        label: "User"
                        OptionSelect {
                            options: window.identities.map((identity, i) => ({ value: i, label: identity.displayName }))
                            value: window.identities.indexOf(window.flow?.selectedIdentity)
                            onPicked: value => { if (window.flow) window.flow.selectedIdentity = window.identities[value] }
                        }
                    }
                    StyledText {
                        visible: window.identities.length === 1
                        Layout.fillWidth: true
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                        text: `As ${window.flow?.selectedIdentity?.displayName ?? ""}`
                    }

                    TextField {
                        id: password
                        Layout.fillWidth: true
                        fieldWidth: 0
                        placeholder: (window.flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
                        echoMode: window.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        invalid: window.wrong
                        onTextChanged: if (text !== "") window.wrong = false
                        onAccepted: window.submit()
                        Keys.onEscapePressed: window.cancel()
                        Component.onCompleted: focusInput()
                    }

                    // Polkit's own messages (e.g. a fingerprint hint), else
                    // ours for a rejected password.
                    StyledText {
                        readonly property string error: window.wrong ? "Wrong password, try again" : ""
                        visible: text !== ""
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        size: "sm"
                        color: window.flow?.supplementaryIsError || (window.wrong && !window.flow?.supplementaryMessage)
                            ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                        text: window.flow?.supplementaryMessage || error
                    }

                    FlexRow {
                        Layout.alignment: Qt.AlignRight
                        gap: Look.gap.items
                        Button {
                            text: "Cancel"
                            onClicked: window.cancel()
                        }
                        Button {
                            variant: "primary"
                            text: window.busy ? "Checking…" : "Authenticate"
                            enabled: !window.busy
                            onClicked: window.submit()
                        }
                    }
                }
            }
        }
    }
}
