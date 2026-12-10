import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup from the bar's password button: the pass store's entries, with
// search. Picking one copies its password (or username) to the clipboard
// and closes; GPG asks for the passphrase if it isn't cached. The copy is
// cleared after a while (Settings › Widgets › Passwords). Lock makes
// gpg-agent forget the passphrase.
//
// Keys: type to search, Up/Down to move, Enter to copy the password,
// Shift+Enter the username, Esc to close.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // qs ipc -c vicshell call pass toggle
    IpcHandler {
        target: "pass"
        function toggle(): void { root.toggle() }
        // qs ipc -c vicshell call pass lock
        function lock(): void { Pass.lock() }
    }

    onVisibleChanged: {
        if (!visible) return
        search.clear()
        list.currentIndex = 0
        Pass.refresh()
        search.focusInput()
    }

    // Every word of the search somewhere in the name: "gh pers" finds
    // github/personal.
    readonly property var words: search.text.trim().toLowerCase().split(/\s+/).filter(w => w !== "")
    readonly property var shown: words.length === 0 ? Pass.entries
        : Pass.entries.filter(name => words.every(w => name.toLowerCase().includes(w)))

    function pick(name, field) {
        if (!name) return
        root.visible = false
        Pass.copy(name, field)
    }

    FlexColumn {
        gap: Look.gap.group

        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            StyledText {
                Layout.fillWidth: true
                font.bold: true
                text: "Passwords"
            }
            LinkButton {
                visible: Pass.onClipboard !== null
                text: "Clear clipboard"
                onClicked: Pass.clearNow()
            }
            // Forget the passphrase: the next copy asks for it again.
            LinkButton {
                visible: Pass.unlocked
                text: "Lock"
                onClicked: Pass.lock()
            }
        }

        TextField {
            id: search
            Layout.preferredWidth: root.listWidth
            fieldWidth: root.listWidth
            placeholder: "Search"

            Keys.onReturnPressed: event => root.pick(root.shown[list.currentIndex], event.modifiers & Qt.ShiftModifier ? "user" : "password")
            Keys.onEnterPressed: event => root.pick(root.shown[list.currentIndex], event.modifiers & Qt.ShiftModifier ? "user" : "password")
            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
            Keys.onDownPressed: list.currentIndex = Math.min(root.shown.length - 1, list.currentIndex + 1)
            Keys.onEscapePressed: root.visible = false
        }

        Separator {}

        StyledText {
            visible: root.shown.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.activePalette.mutedForeground
            text: !Pass.loaded ? "Loading…"
                : !Pass.available ? `No password store at ${Pass.storeDir}`
                : Pass.entries.length === 0 ? "The store is empty"
                : "No matches"
        }

        ListView {
            id: list
            visible: root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            model: root.shown
            onModelChanged: currentIndex = 0
            highlightMoveDuration: 0

            delegate: PickerRow {
                id: entry
                required property string modelData
                required property int index
                readonly property int slash: modelData.lastIndexOf("/")
                readonly property bool hovered: containsMouse || userButton.containsMouse || passwordButton.containsMouse

                width: ListView.view.width
                active: index === list.currentIndex
                onClicked: root.pick(modelData, "password")
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                // Folder, muted, then the entry's own name
                StyledText {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    elide: Text.ElideLeft
                    textFormat: Text.StyledText
                    text: (entry.slash >= 0
                        ? `<font color="${Theme.activePalette.mutedForeground}">${root.escapeHtml(entry.modelData.slice(0, entry.slash + 1))}</font>` : "")
                        + root.escapeHtml(entry.modelData.slice(entry.slash + 1))
                }

                BoxIconButton {
                    id: userButton
                    opacity: entry.hovered || entry.active ? 1 : 0
                    icon: Icons.account
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: root.pick(entry.modelData, "user")
                }
                BoxIconButton {
                    id: passwordButton
                    Layout.rightMargin: Look.spacing.xs
                    opacity: entry.hovered || entry.active ? 1 : 0
                    icon: Icons.key
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: root.pick(entry.modelData, "password")
                }
            }
        }

        StyledText {
            visible: root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            wrapMode: Text.Wrap
            size: "sm"
            color: Theme.activePalette.mutedForeground
            text: "Enter copies the password, Shift+Enter the username"
        }
    }

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }
}
