import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// The login and lock screens' card: whatever is put in it (who's logging in)
// over a password field and a line under it. It only shows state; the
// screen using it runs the attempts and sets:
//   busy     an attempt is under way: the field is disabled and the line
//            says "Checking…" (PAM can take a few seconds)
//   error    in red under the field (clear it on edited())
//   info     PAM's other messages, muted
//   awaiting a further question is asked in the field (`prompt`), shown on
//            the line too, as the placeholder hides once the field is focused
// Enter in the field emits submitted(text) and clears it; typing emits
// edited().
Box {
    id: root

    // Children go above the field, in a column.
    default property alias header: header.content

    property string prompt: "Password"
    property bool echo: false
    property string error: ""
    property string info: ""
    property bool busy: false
    property bool awaiting: false
    // Whether there's anyone to log in as.
    property bool ready: true

    signal submitted(string text)
    signal edited()

    function focusField() { field.focusInput() }
    function clear() { field.clear() }
    // A short shake, on a wrong password.
    function shake() { shaker.restart() }

    width: Look.px(420)
    height: column.implicitHeight + padding * 2
    color: Theme.surface(Theme.activePalette.popover)
    border.width: Look.borderWidth
    border.color: Theme.activePalette.border

    transform: Translate { id: offset }
    SequentialAnimation {
        id: shaker
        NumberAnimation { target: offset; property: "x"; to: Look.px(-10); duration: 50 }
        NumberAnimation { target: offset; property: "x"; to: Look.px(10); duration: 70 }
        NumberAnimation { target: offset; property: "x"; to: Look.px(-6); duration: 60 }
        NumberAnimation { target: offset; property: "x"; to: Look.px(4); duration: 50 }
        NumberAnimation { target: offset; property: "x"; to: 0; duration: 40 }
    }

    // Box's own slot, named: children of this file would go to `header`.
    content: FlexColumn {
        id: column
        width: parent.width
        gap: Look.gap.section

        FlexColumn {
            id: header
            Layout.fillWidth: true
            gap: Look.gap.section
        }

        FlexColumn {
            Layout.fillWidth: true
            gap: Look.gap.items

            TextField {
                id: field
                Layout.fillWidth: true
                fieldWidth: 0
                enabled: !root.busy && root.ready
                placeholder: root.prompt
                echoMode: root.echo ? TextInput.Normal : TextInput.Password
                invalid: root.error !== ""
                onTextChanged: if (text !== "") root.edited()
                onAccepted: {
                    const text = field.text
                    field.clear()
                    root.submitted(text)
                }
                Component.onCompleted: focusInput()
            }

            // Always there, a line high even when empty, so the card keeps
            // its size as messages come and go. A long one (PAM's lockout
            // notice) wraps onto more lines.
            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: root.error !== "" ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                text: root.error || (root.busy ? "Checking…" : root.awaiting ? root.prompt : root.info)
            }
        }
    }
}
