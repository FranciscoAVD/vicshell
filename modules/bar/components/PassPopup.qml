import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Popup from the bar's password button: the pass store's entries, with
// search. Picking one copies its password (or username) to the clipboard
// and closes; GPG asks for the passphrase if it isn't cached. The copy is
// cleared after a while (Settings › Widgets › Passwords). Lock makes
// gpg-agent forget the passphrase.
//
// Each entry's ⋯ (or Right) opens its actions: copy, edit (in a terminal),
// rename or move, delete. + (Ctrl+N) adds one. Those replace the list
// until done; Esc goes back.
//
// Keys in the list: type to search, Up/Down to move, Enter to copy the
// password, Shift+Enter the username, Right for actions, Ctrl+N new,
// F2 rename, Ctrl+E edit, Delete delete, Esc to close.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // list | actions | new | rename | delete
    property string mode: "list"
    // The entry the actions or forms are for.
    property string target: ""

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
        showList()
        Pass.refresh()
    }

    // Every word of the search somewhere in the name: "gh pers" finds
    // github/personal.
    readonly property var words: search.text.trim().toLowerCase().split(/\s+/).filter(w => w !== "")
    readonly property var shown: words.length === 0 ? Pass.entries
        : Pass.entries.filter(name => words.every(w => name.toLowerCase().includes(w)))
    readonly property string current: shown[list.currentIndex] ?? ""

    function pick(name, field) {
        if (!name) return
        root.visible = false
        Pass.copy(name, field)
    }

    function showList() {
        mode = "list"
        list.currentIndex = Math.max(0, shown.indexOf(target))
        search.focusInput()
    }
    function open(newMode, name) {
        if (newMode !== "new" && !name) return
        target = name ?? ""
        mode = newMode
    }
    function edit(name) {
        if (!name) return
        root.visible = false
        Pass.edit(name)
    }

    // Listen for the result of a change made here, to go back to the list
    // on success or show the error in the form.
    property string pendingAction: ""
    property string formError: ""
    Connections {
        target: Pass
        function onChanged(action, name, newName) {
            if (action !== root.pendingAction) return
            root.pendingAction = ""
            root.target = action === "rename" ? newName : action === "add" ? name : ""
            if (action === "add" && newForm.copyAfter) root.visible = false
            else root.showList()
        }
        function onChangeFailed(action, name, error) {
            if (action !== root.pendingAction) return
            root.pendingAction = ""
            root.formError = error || "It didn't work"
        }
    }
    onModeChanged: { formError = ""; pendingAction = "" }

    function escapeHtml(text) {
        return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;")
    }
    // "home/router/wifi" with the folder muted
    function styledName(name) {
        const slash = name.lastIndexOf("/")
        return (slash >= 0 ? `<font color="${Theme.activePalette.mutedForeground}">${escapeHtml(name.slice(0, slash + 1))}</font>` : "")
            + escapeHtml(name.slice(slash + 1))
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: a back arrow in the forms, the title, then actions
        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            BoxIconButton {
                visible: root.mode !== "list"
                icon: Icons.arrowLeft
                size: "sm"
                padding: Look.spacing.xs
                onClicked: root.showList()
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideLeft
                font.bold: true
                textFormat: Text.StyledText
                text: root.mode === "list" ? "Passwords"
                    : root.mode === "new" ? "New password"
                    : root.styledName(root.target)
            }
            LinkButton {
                visible: root.mode === "list" && Pass.onClipboard !== null
                text: "Clear clipboard"
                onClicked: Pass.clearNow()
            }
            // Forget the passphrase: the next copy asks for it again.
            LinkButton {
                visible: root.mode === "list" && Pass.unlocked
                text: "Lock"
                onClicked: Pass.lock()
            }
            BoxIconButton {
                visible: root.mode === "list" && Pass.available
                icon: Icons.plus
                size: "sm"
                padding: Look.spacing.xs
                onClicked: root.open("new")
            }
        }

        // List -----------------------------------------------------------

        TextField {
            id: search
            visible: root.mode === "list"
            Layout.preferredWidth: root.listWidth
            fieldWidth: root.listWidth
            placeholder: "Search"

            Keys.onReturnPressed: event => root.pick(root.current, event.modifiers & Qt.ShiftModifier ? "user" : "password")
            Keys.onEnterPressed: event => root.pick(root.current, event.modifiers & Qt.ShiftModifier ? "user" : "password")
            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
            Keys.onDownPressed: list.currentIndex = Math.min(root.shown.length - 1, list.currentIndex + 1)
            Keys.onEscapePressed: root.visible = false
            // Reaches here only with the cursor at the end of the search.
            Keys.onRightPressed: root.open("actions", root.current)
            onKeyPressed: event => {
                const ctrl = event.modifiers & Qt.ControlModifier
                if (ctrl && event.key === Qt.Key_N) root.open("new")
                else if (ctrl && event.key === Qt.Key_E) root.edit(root.current)
                else if (event.key === Qt.Key_F2) root.open("rename", root.current)
                // With search text, Delete edits it instead.
                else if (event.key === Qt.Key_Delete && search.text === "") root.open("delete", root.current)
                else return
                event.accepted = true
            }
        }

        Separator { visible: root.mode === "list" }

        StyledText {
            visible: root.mode === "list" && root.shown.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.activePalette.mutedForeground
            text: !Pass.loaded ? "Loading…"
                : !Pass.available ? `No password store at ${Pass.storeDir}`
                : Pass.entries.length === 0 ? "The store is empty. Ctrl+N adds a password."
                : "No matches. Ctrl+N adds one by that name."
        }

        ListView {
            id: list
            visible: root.mode === "list" && root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            model: root.shown
            onModelChanged: currentIndex = Math.max(0, root.shown.indexOf(root.target))
            highlightMoveDuration: 0

            delegate: PickerRow {
                id: entry
                required property string modelData
                required property int index
                readonly property bool hovered: containsMouse || userButton.containsMouse
                    || passwordButton.containsMouse || moreButton.containsMouse

                width: ListView.view.width
                active: index === list.currentIndex
                onClicked: root.pick(modelData, "password")
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                StyledText {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    elide: Text.ElideLeft
                    textFormat: Text.StyledText
                    text: root.styledName(entry.modelData)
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
                    opacity: entry.hovered || entry.active ? 1 : 0
                    icon: Icons.key
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: root.pick(entry.modelData, "password")
                }
                BoxIconButton {
                    id: moreButton
                    Layout.rightMargin: Look.spacing.xs
                    opacity: entry.hovered || entry.active ? 1 : 0
                    icon: Icons.dots
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: root.open("actions", entry.modelData)
                }
            }
        }

        StyledText {
            visible: root.mode === "list" && root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            wrapMode: Text.Wrap
            size: "sm"
            color: Theme.activePalette.mutedForeground
            text: "Enter copies the password, Shift+Enter the username, Right for more"
        }

        // Actions --------------------------------------------------------

        FlexColumn {
            id: actions
            visible: root.mode === "actions"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.list

            readonly property var items: [
                { icon: Icons.key, label: "Copy password", run: () => root.pick(root.target, "password") },
                { icon: Icons.account, label: "Copy username", run: () => root.pick(root.target, "user") },
                { icon: Icons.pencil, label: "Edit in terminal", run: () => root.edit(root.target) },
                { icon: Icons.rename, label: "Rename or move", run: () => root.open("rename", root.target) },
                { icon: Icons.trash, label: "Delete", run: () => root.open("delete", root.target), destructive: true },
            ]
            property int currentIndex: 0

            onVisibleChanged: if (visible) { currentIndex = 0; forceActiveFocus() }
            Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
            Keys.onDownPressed: currentIndex = Math.min(items.length - 1, currentIndex + 1)
            Keys.onReturnPressed: items[currentIndex].run()
            Keys.onEnterPressed: items[currentIndex].run()
            Keys.onEscapePressed: root.showList()
            Keys.onLeftPressed: root.showList()

            Repeater {
                model: actions.items

                PickerRow {
                    required property var modelData
                    required property int index
                    active: index === actions.currentIndex
                    activeFocusOnTab: false
                    onContainsMouseChanged: if (containsMouse) actions.currentIndex = index
                    onClicked: modelData.run()

                    Icon {
                        Layout.margins: Look.padding.control
                        icon: modelData.icon
                        color: modelData.destructive ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                    }
                    StyledText {
                        Layout.fillWidth: true
                        color: modelData.destructive ? Theme.activePalette.destructive : Theme.activePalette.foreground
                        text: modelData.label
                    }
                }
            }
        }

        // New ------------------------------------------------------------

        FlexColumn {
            id: newForm
            visible: root.mode === "new"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            property bool generate: true
            property int length: 24
            property bool symbols: true
            property bool copyAfter: true
            property bool tried: false
            readonly property string problem: Pass.nameProblem(nameField.text.trim())

            function save() {
                tried = true
                if (problem !== "" || root.pendingAction !== "") return
                if (!generate && newPassword.text === "") { newPassword.focusInput(); return }
                root.formError = ""
                root.pendingAction = "add"
                Pass.add(nameField.text.trim(), newUser.text.trim(), generate ? null : newPassword.text,
                         length, symbols, copyAfter)
                newPassword.clear()
            }

            onVisibleChanged: {
                if (!visible) return
                tried = false
                generate = true
                // Start from what was searched for.
                nameField.text = search.text.trim()
                newUser.clear()
                newPassword.clear()
                nameField.focusInput()
            }
            Keys.onEscapePressed: root.showList()

            TextField {
                id: nameField
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: "Name, e.g. email/work"
                invalid: newForm.tried && newForm.problem !== ""
                onAccepted: newForm.save()
            }
            TextField {
                id: newUser
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: "Username (optional)"
                onAccepted: newForm.save()
            }
            SegmentedControl {
                model: ["Generate", "Type it"]
                currentIndex: newForm.generate ? 0 : 1
                onActivated: index => {
                    newForm.generate = index === 0
                    if (!newForm.generate) newPassword.focusInput()
                }
            }
            SettingRow {
                visible: newForm.generate
                label: "Length"
                OptionSelect {
                    options: [16, 20, 24, 32, 48].map(n => ({ value: n, label: `${n} characters` }))
                    value: newForm.length
                    onPicked: value => newForm.length = value
                }
            }
            SettingRow {
                visible: newForm.generate
                label: "Symbols"
                Toggle {
                    checked: newForm.symbols
                    onToggled: checked => newForm.symbols = checked
                }
            }
            TextField {
                id: newPassword
                visible: !newForm.generate
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: "Password"
                echoMode: TextInput.Password
                invalid: newForm.tried && !newForm.generate && text === ""
                onAccepted: newForm.save()
            }
            SettingRow {
                label: "Copy it after saving"
                Toggle {
                    checked: newForm.copyAfter
                    onToggled: checked => newForm.copyAfter = checked
                }
            }

            StyledText {
                readonly property string message: root.formError || (newForm.tried ? newForm.problem : "")
                visible: message !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: message
            }

            FlexRow {
                Layout.alignment: Qt.AlignRight
                gap: Look.gap.items
                Button {
                    text: "Cancel"
                    onClicked: root.showList()
                }
                Button {
                    variant: "primary"
                    text: root.pendingAction === "add" ? "Saving…" : "Save"
                    enabled: root.pendingAction === ""
                    onClicked: newForm.save()
                }
            }
        }

        // Rename ---------------------------------------------------------

        FlexColumn {
            id: renameForm
            visible: root.mode === "rename"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            readonly property string newName: renameField.text.trim()
            readonly property string problem: newName === root.target ? "" : Pass.nameProblem(newName)
            property bool tried: false

            function save() {
                tried = true
                if (newName === root.target) { root.showList(); return }
                if (problem !== "" || root.pendingAction !== "") return
                root.formError = ""
                root.pendingAction = "rename"
                Pass.rename(root.target, newName)
            }

            onVisibleChanged: {
                if (!visible) return
                tried = false
                renameField.text = root.target
                renameField.focusInput()
            }
            Keys.onEscapePressed: root.showList()

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: "A slash moves it into that folder, e.g. work/github."
            }
            TextField {
                id: renameField
                Layout.fillWidth: true
                fieldWidth: 0
                placeholder: "New name"
                invalid: renameForm.tried && renameForm.problem !== ""
                onAccepted: renameForm.save()
            }
            StyledText {
                readonly property string message: root.formError || (renameForm.tried ? renameForm.problem : "")
                visible: message !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: message
            }
            FlexRow {
                Layout.alignment: Qt.AlignRight
                gap: Look.gap.items
                Button {
                    text: "Cancel"
                    onClicked: root.showList()
                }
                Button {
                    variant: "primary"
                    text: root.pendingAction === "rename" ? "Renaming…" : "Rename"
                    enabled: root.pendingAction === ""
                    onClicked: renameForm.save()
                }
            }
        }

        // Delete ---------------------------------------------------------

        FlexColumn {
            id: deleteForm
            visible: root.mode === "delete"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            function confirm() {
                if (root.pendingAction !== "") return
                root.formError = ""
                root.pendingAction = "delete"
                Pass.remove(root.target)
            }

            onVisibleChanged: if (visible) forceActiveFocus()
            Keys.onEscapePressed: root.showList()
            Keys.onReturnPressed: confirm()
            Keys.onEnterPressed: confirm()

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Delete this password? It stays in the store's git history."
            }
            StyledText {
                visible: root.formError !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: root.formError
            }
            FlexRow {
                Layout.alignment: Qt.AlignRight
                gap: Look.gap.items
                Button {
                    text: "Cancel"
                    onClicked: root.showList()
                }
                Button {
                    variant: "primary"
                    text: root.pendingAction === "delete" ? "Deleting…" : "Delete"
                    enabled: root.pendingAction === ""
                    onClicked: deleteForm.confirm()
                }
            }
        }
    }
}
