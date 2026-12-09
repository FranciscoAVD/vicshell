import QtQuick
import Quickshell
import Quickshell.Services.Polkit
import qs.components.settings

// Polkit authentication agent: when an app asks for an administrator's
// password (pkexec, system settings, installing updates, mounting a
// drive), an AuthDialog asks for it. vicshell is the session's only agent.
//
// sudo in a terminal doesn't go through polkit: it asks in the terminal.
Scope {
    id: root

    PolkitAgent { id: agent }

    LazyLoader {
        active: agent.isActive && agent.flow !== null

        AuthDialog {
            id: dialog

            // Null for a moment while the dialog closes (the agent drops
            // the request first), hence the ?. below.
            readonly property AuthFlow flow: agent.flow
            readonly property var identities: flow?.identities ?? []

            message: flow?.message ?? ""
            // Who authenticates: named when there's one choice, a picker
            // (below) when several users can, e.g. everyone in wheel.
            detail: identities.length === 1 ? `As ${flow?.selectedIdentity?.displayName ?? ""}` : ""
            prompt: (flow?.inputPrompt ?? "").replace(/:\s*$/, "") || "Password"
            echo: flow?.responseVisible ?? false
            busy: !flow?.isResponseRequired
            // Polkit's own messages (e.g. a fingerprint hint).
            info: flow?.supplementaryIsError ? "" : flow?.supplementaryMessage ?? ""

            onSubmitted: response => flow?.submit(response)
            onCancelled: flow?.cancelAuthenticationRequest()

            Connections {
                target: dialog.flow
                function onAuthenticationFailed() {
                    dialog.error = dialog.flow?.supplementaryIsError && dialog.flow.supplementaryMessage
                        ? dialog.flow.supplementaryMessage : "Wrong password, try again"
                }
                function onIsResponseRequiredChanged() { if (dialog.flow?.isResponseRequired) dialog.reset() }
            }

            SettingRow {
                visible: dialog.identities.length > 1
                label: "User"
                OptionSelect {
                    options: dialog.identities.map((identity, i) => ({ value: i, label: identity.displayName }))
                    value: dialog.identities.indexOf(dialog.flow?.selectedIdentity)
                    onPicked: value => { if (dialog.flow) dialog.flow.selectedIdentity = dialog.identities[value] }
                }
            }
        }
    }
}
