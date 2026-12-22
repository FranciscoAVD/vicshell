import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// One palette colour: its variable name, the contrast against the colour it
// sits on (for text colours), a swatch and a hex field. Emits edited() as
// it's typed, whenever the field holds a valid hex that differs from
// `value`, so previews follow along; anything left invalid snaps back when
// the field is left.
FlexRow {
    id: root

    property string key
    property string value
    // The colour this one sits on ("" when it isn't a text colour).
    property string baseValue: ""

    signal edited(string hex)

    readonly property real ratio: baseValue ? Theme.contrast(value, baseValue) : 0

    // Typing breaks the field's binding; keep it in step. Not while it
    // already says the same (an edit coming back): that would move the
    // cursor mid-typing.
    onValueChanged: if (root.normalized(hex.text) !== value) hex.text = value
    function normalized(text) { return text.trim().toLowerCase() }

    Layout.fillWidth: true
    gap: Look.gap.group

    StyledText { Layout.fillWidth: true; text: root.key }
    StyledText {
        visible: root.baseValue !== ""
        size: "sm"
        color: root.ratio < 4.5 ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
        text: `${root.ratio.toFixed(1)}:1`
    }
    Rectangle {
        implicitWidth: Look.px(28)
        implicitHeight: hex.implicitHeight
        radius: Look.radius.control
        color: root.value
        border.width: Look.borderWidth
        border.color: Theme.activePalette.input
    }
    TextField {
        id: hex
        fieldWidth: Look.px(100)
        text: root.value
        invalid: !Theme.isHex(text)
        onTextChanged: {
            const t = root.normalized(text)
            if (Theme.isHex(t) && t !== root.value) root.edited(t)
        }
        onEditingFinished: if (!Theme.isHex(root.normalized(text))) text = root.value
    }
}
