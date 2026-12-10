import QtQuick
import qs.config

// Single-line text input styled like Select's field: `input` border, `ring`
// while focused, `destructive` when invalid. Handle onAccepted (Enter) or
// onEditingFinished (Enter or focus loss).
// Set echoMode for passwords.
Item {
    id: root

    property alias text: input.text
    property alias echoMode: input.echoMode
    property string placeholder: ""
    property real fieldWidth: Look.px(220)
    // Red border, e.g. for a value that doesn't parse.
    property bool invalid: false

    signal accepted()
    // Enter, or focus leaving the field.
    signal editingFinished()
    // Every key, before the field acts on it: accept the event to keep it
    // from the field, for shortcuts the field would otherwise take (Delete,
    // Ctrl+E). Keys the field doesn't use (Up, Down, Esc, Enter after
    // accepted) reach this item's own Keys handlers afterwards instead.
    signal keyPressed(var event)

    function focusInput() { input.forceActiveFocus() }
    function clear() { input.clear() }

    implicitWidth: fieldWidth
    implicitHeight: input.implicitHeight + Look.padding.control * 2

    Rectangle {
        anchors.fill: parent
        radius: Look.radius.control
        color: "transparent"
        border.width: Look.borderWidth
        border.color: root.invalid ? Theme.activePalette.destructive
                    : input.activeFocus ? Theme.activePalette.ring : Theme.activePalette.input
    }

    TextInput {
        id: input
        anchors.fill: parent
        anchors.margins: Look.padding.control
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        font.family: Theme.activeFont
        font.pointSize: Theme.fontSize.base
        color: Theme.activePalette.foreground
        selectionColor: Theme.activePalette.primary
        selectedTextColor: Theme.activePalette.primaryForeground
        activeFocusOnTab: true
        onAccepted: root.accepted()
        onEditingFinished: root.editingFinished()
        Keys.priority: Keys.BeforeItem
        Keys.onPressed: event => root.keyPressed(event)

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === "" && !input.activeFocus
            text: root.placeholder
            color: Theme.activePalette.mutedForeground
        }
    }
}
