import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config

// Dropdown select. Shows the current option; click to open a list of all
// options below it (flips above if there's no room), click one to pick it.
//
//   Select {
//       model: Theme.fonts
//       currentIndex: Theme.fonts.indexOf(Theme.activeFont)
//       fontOf: font => font                // optional: preview in that font
//       onActivated: index => ...           // write the choice back
//   }
//
// Optional per-option hooks: labelOf (text, defaults to the item itself or
// its `name`), fontOf (font family) and swatchesOf (list of colours).
MouseArea {
    id: root

    property var model: []
    property int currentIndex: -1
    property var labelOf: item => typeof item === "string" ? item : item.name
    property var fontOf: null
    property var swatchesOf: null
    property real fieldWidth: Look.px(220)

    signal activated(int index)

    readonly property var currentItem: model[currentIndex]

    implicitWidth: fieldWidth
    implicitHeight: field.implicitHeight
    cursorShape: Qt.PointingHandCursor
    onClicked: list.visible ? list.visible = false
                            : (Date.now() - list.closedAt > 250 && (list.visible = true))

    // Keyboard: Tab focuses it; Enter, Space or Down opens the list, where
    // Up / Down (or Tab) move, Enter or Space picks and Esc closes.
    activeFocusOnTab: true
    Keys.onPressed: event => {
        if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space, Qt.Key_Down].includes(event.key)) {
            list.visible = true
            event.accepted = true
        }
    }
    FocusRing {}

    // One option: optional swatches + label. Used in the field and the list.
    component OptionContent: FlexRow {
        id: option
        required property var item

        Layout.fillWidth: true
        gap: Look.gap.icon

        Repeater {
            model: root.swatchesOf && option.item ? root.swatchesOf(option.item) : []

            delegate: Rectangle {
                required property color modelData

                implicitWidth: 10
                implicitHeight: 10
                radius: Look.radius.inline
                color: modelData
                border.width: Look.borderWidth
                border.color: Theme.activePalette.border
            }
        }
        StyledText {
            Layout.fillWidth: true
            elide: Text.ElideRight
            text: option.item ? root.labelOf(option.item) : ""
            font.family: root.fontOf && option.item ? root.fontOf(option.item) : Theme.activeFont
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: Look.radius.control
        color: "transparent"
        border.width: Look.borderWidth
        // shadcn input: `input` border, `ring` while hovered or open
        border.color: root.containsMouse || list.visible ? Theme.activePalette.ring : Theme.activePalette.input
    }

    FlexRow {
        id: field
        anchors.fill: parent
        padding: Look.padding.control
        gap: Look.gap.icon

        OptionContent { item: root.currentItem }
        Icon { icon: Icons.chevronDown; size: "sm" }
    }

    // While the list is open, cover the window this select lives in so any
    // press outside the list closes it. (The popup's compositor grab doesn't
    // reliably dismiss on clicks in the parent window.) The press is
    // swallowed, so clicking the field itself just closes the list.
    // Moved into the window only while open: moving it while the window is
    // still being set up (a Select in a popup that's opening) or torn down
    // crashes Qt.
    MouseArea {
        parent: list.visible ? root.QsWindow.contentItem : root
        anchors.fill: parent
        z: 10000
        visible: list.visible
        onPressed: list.visible = false
    }

    PopupWindow {
        id: list

        // When the list last closed (ms): ignore the click that closed it
        // by landing on the field, or it would immediately reopen.
        property real closedAt: 0
        // Opened from the keyboard: focus the current option, and return
        // focus to the field on close.
        property bool fromKeyboard: false
        onVisibleChanged: {
            if (visible) {
                fromKeyboard = root.activeFocus
                if (fromKeyboard)
                    Qt.callLater(() => optionRows.itemAt(Math.max(0, root.currentIndex))?.forceActiveFocus(Qt.TabFocusReason))
            } else {
                closedAt = Date.now()
                if (fromKeyboard) root.forceActiveFocus(Qt.TabFocusReason)
            }
        }

        grabFocus: true
        color: "transparent"
        implicitWidth: root.width
        implicitHeight: Math.min(box.implicitHeight, 320)

        anchor.item: root
        anchor.rect.x: 0
        anchor.rect.y: 0
        anchor.rect.width: root.width
        anchor.rect.height: root.height + Look.popupOffset
        anchor.edges: Edges.Bottom | Edges.Left
        anchor.gravity: Edges.Bottom | Edges.Right

        Box {
            id: box
            anchors.fill: parent
            padding: Look.padding.list
            color: Theme.surface(Theme.activePalette.popover)
            border.width: Look.borderWidth
            border.color: Theme.activePalette.border

            Flickable {
                anchors.fill: parent
                implicitWidth: options.implicitWidth
                implicitHeight: options.implicitHeight
                contentHeight: options.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                FlexColumn {
                    id: options
                    width: parent.width
                    gap: Look.gap.list

                    Repeater {
                        id: optionRows
                        model: root.model

                        delegate: PickerRow {
                            required property var modelData
                            required property int index

                            Keys.onUpPressed: optionRows.itemAt(Math.max(0, index - 1))?.forceActiveFocus(Qt.TabFocusReason)
                            Keys.onDownPressed: optionRows.itemAt(Math.min(optionRows.count - 1, index + 1))?.forceActiveFocus(Qt.TabFocusReason)
                            Keys.onEscapePressed: list.visible = false

                            active: index === root.currentIndex
                            onClicked: {
                                list.visible = false
                                root.activated(index)
                            }

                            OptionContent { item: modelData }
                        }
                    }
                }
            }
        }
    }
}
