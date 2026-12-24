import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Popup from the bar's containers button: Docker's containers, running ones
// first, with search. Each row starts or stops its container; picking one
// opens its actions: open its ports in the browser, logs and a shell (in a
// terminal), restart, pause, delete. + (Ctrl+N) makes a new one from a
// template (ContainerTemplates). Those replace the list until done; Esc goes
// back.
//
// Keys in the list: type to search, Up/Down to move, Enter or Right for
// actions, Ctrl+N new, Esc to close.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // list | actions | delete | templates | create
    property string mode: "list"
    // The container (its id) the actions are for.
    property string target: ""
    readonly property var container: Containers.byId[target] ?? null
    // Gone, e.g. deleted from a terminal.
    onContainerChanged: if (container === null && ["actions", "delete"].includes(mode)) showList()
    // The template the new container is made from.
    property var template: null

    // qs ipc -p /usr/local/share/vicshell call containers toggle
    IpcHandler {
        target: "containers"
        function toggle(): void { root.toggle() }
    }

    onVisibleChanged: {
        Containers.watching = visible
        if (!visible) return
        search.clear()
        target = ""
        showList()
    }

    // Every word of the search somewhere in the name or image. Ids, so rows
    // stay put as the containers' details refresh.
    readonly property var words: search.text.trim().toLowerCase().split(/\s+/).filter(w => w !== "")
    readonly property var shown: Containers.list
        .filter(c => words.every(w => `${c.name} ${c.image}`.toLowerCase().includes(w)))
        .map(c => c.id)

    function showList() {
        mode = "list"
        list.currentIndex = Math.max(0, shown.indexOf(target))
        search.focusInput()
    }
    function open(newMode, id) {
        if (!id) return
        target = id
        mode = newMode
    }
    function showTemplates() {
        if (Containers.problem !== "") return
        ContainerTemplates.refresh()
        mode = "templates"
        templateSearch.clear()
        templateList.currentIndex = 0
        templateSearch.focusInput()
    }
    function openTemplate(t) {
        if (!t || t.problem !== "") return
        template = t
        mode = "create"
    }
    // Back one screen: the form to the templates, the rest to the list.
    function back() {
        if (mode === "create") showTemplates()
        else showList()
    }
    // Do it and go back to the list, which shows how it's going.
    function run(action) {
        Containers.run(action, target)
        showList()
    }
    function leave(action) {
        action()
        root.visible = false
    }

    function stateColor(c) {
        if (c?.state === "restarting" || c?.state === "dead" || c?.status.includes("(unhealthy)"))
            return Theme.activePalette.destructive
        return c?.state === "running" ? Theme.activePalette.primary : Theme.activePalette.mutedForeground
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: a back arrow in the actions, the title, how many run
        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            BoxIconButton {
                visible: root.mode !== "list"
                icon: Icons.arrowLeft
                size: "sm"
                padding: Look.spacing.xs
                onClicked: root.back()
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.bold: true
                textFormat: Text.PlainText
                text: root.mode === "list" ? "Containers"
                    : root.mode === "templates" ? "New container"
                    : root.mode === "create" ? `New ${root.template?.name ?? ""}`
                    : root.container?.name ?? ""
            }
            StyledText {
                visible: root.mode === "list" && Containers.list.length > 0
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: `${Containers.running} of ${Containers.list.length} running`
            }
            BoxIconButton {
                visible: root.mode === "list" && Containers.loaded && Containers.problem === ""
                icon: Icons.plus
                size: "sm"
                padding: Look.spacing.xs
                onClicked: root.showTemplates()
            }
            LinkButton {
                visible: root.mode === "templates"
                text: "Edit templates"
                onClicked: root.leave(() => ContainerTemplates.openFolder())
            }
        }

        // List -----------------------------------------------------------

        TextField {
            id: search
            visible: root.mode === "list"
            Layout.preferredWidth: root.listWidth
            fieldWidth: root.listWidth
            placeholder: "Search"
            onTextChanged: list.currentIndex = 0
            onAccepted: root.open("actions", root.shown[list.currentIndex])

            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
            Keys.onDownPressed: list.currentIndex = Math.min(root.shown.length - 1, list.currentIndex + 1)
            Keys.onEscapePressed: root.visible = false
            // Reaches here only with the cursor at the end of the search.
            Keys.onRightPressed: root.open("actions", root.shown[list.currentIndex])
            onKeyPressed: event => {
                if (!(event.modifiers & Qt.ControlModifier) || event.key !== Qt.Key_N) return
                root.showTemplates()
                event.accepted = true
            }
        }

        Separator { visible: root.mode === "list" }

        StyledText {
            visible: root.mode === "list" && Containers.error !== ""
            Layout.preferredWidth: root.listWidth
            wrapMode: Text.Wrap
            size: "sm"
            color: Theme.activePalette.destructive
            textFormat: Text.PlainText
            text: Containers.error
        }

        StyledText {
            visible: root.mode === "list" && root.shown.length === 0 && ContainerTemplates.creating.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.activePalette.mutedForeground
            textFormat: Text.PlainText
            text: !Containers.loaded ? "Loading…"
                : Containers.problem === "missing" ? "Docker isn't installed"
                : Containers.problem === "denied" ? "Your user isn't allowed to use Docker"
                : Containers.problem === "stopped" ? "Docker isn't running"
                : Containers.problem === "error" ? Containers.problemText || "Docker didn't answer"
                : Containers.list.length === 0 ? "No containers. Ctrl+N makes one from a template."
                : "No matches"
        }
        // Closes the popup, which would cover the password prompt.
        Button {
            visible: root.mode === "list" && Containers.problem === "stopped"
            Layout.alignment: Qt.AlignHCenter
            icon: Icons.play
            text: "Start Docker"
            onClicked: root.leave(() => Containers.startDocker())
        }

        // On their way: made once the image is downloaded.
        Repeater {
            model: root.mode === "list" ? ContainerTemplates.creating : []

            FlexColumn {
                required property var modelData
                Layout.preferredWidth: root.listWidth
                padding: Look.padding.control
                gap: Look.gap.label

                StyledText { text: modelData.name }
                StyledText {
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    textFormat: Text.PlainText
                    text: `Creating… · ${modelData.template}`
                }
            }
        }

        ListView {
            id: list
            visible: root.mode === "list" && root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: root.shown }
            highlightMoveDuration: 0

            delegate: PickerRow {
                id: entry
                required property string modelData
                required property int index
                readonly property var container: Containers.byId[modelData] ?? null
                readonly property string busy: Containers.busy[modelData] ?? ""
                readonly property bool up: ["running", "paused", "restarting"].includes(container?.state)

                width: ListView.view.width
                active: index === list.currentIndex
                onClicked: root.open("actions", modelData)
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                Icon {
                    Layout.leftMargin: Look.padding.control
                    // The same for every icon, so names line up.
                    Layout.preferredWidth: Look.px(14)
                    horizontalAlignment: Text.AlignHCenter
                    icon: entry.container?.state === "paused" ? Icons.pause
                        : entry.up ? Icons.dot : Icons.dotOutline
                    size: "sm"
                    color: root.stateColor(entry.container)
                }
                FlexColumn {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    gap: Look.gap.label

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: entry.container?.name ?? ""
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                        textFormat: Text.PlainText
                        text: [entry.busy || entry.container?.status, entry.container?.ports.join(", "),
                               entry.container?.image].filter(t => t).join(" · ")
                    }
                }
                BoxIconButton {
                    Layout.rightMargin: Look.spacing.xs
                    enabled: entry.busy === ""
                    opacity: !enabled ? 0 : entry.active || containsMouse ? 1 : 0
                    icon: entry.up ? Icons.stop : Icons.play
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: Containers.run(entry.up ? "stop" : "start", entry.modelData)
                }
            }
        }

        // Actions --------------------------------------------------------

        FlexColumn {
            id: actions
            visible: root.mode === "actions"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.list

            // Plain strings, so a refresh that changes neither leaves the
            // rows below alone.
            readonly property string state: root.container?.state ?? ""
            readonly property string links: root.container?.links.join(" ") ?? ""
            readonly property bool hasUrl: !!root.container?.url
            readonly property bool busy: root.target in Containers.busy

            readonly property var items: {
                const up = state === "running"
                const item = (icon, label, run, destructive = false) => ({ icon, label, run, destructive })
                const result = []
                if (up) for (const link of links.split(" ").filter(l => l !== ""))
                    result.push(item(Icons.globe, `Open ${link}`, () => root.leave(() => Containers.openLink(link))))
                if (hasUrl) result.push(item(Icons.clipboard, "Copy connection URL", () => root.leave(() => Containers.copyUrl(root.target))))
                result.push(item(Icons.log, "Logs", () => root.leave(() => Containers.logs(root.target))))
                if (up) result.push(item(Icons.terminal, "Shell", () => root.leave(() => Containers.shell(root.target))))
                if (busy) return result
                if (state === "paused") result.push(item(Icons.play, "Resume", () => root.run("unpause")))
                if (up) result.push(item(Icons.pause, "Pause", () => root.run("pause")))
                if (up || state === "restarting") result.push(item(Icons.restart, "Restart", () => root.run("restart")))
                if (up || state === "paused" || state === "restarting")
                    result.push(item(Icons.stop, "Stop", () => root.run("stop")))
                else {
                    result.push(item(Icons.play, "Start", () => root.run("start")))
                    result.push(item(Icons.trash, "Delete", () => root.open("delete", root.target), true))
                }
                return result
            }
            property int currentIndex: 0
            onItemsChanged: currentIndex = Math.min(currentIndex, items.length - 1)

            onVisibleChanged: if (visible) { currentIndex = 0; forceActiveFocus() }
            Keys.onUpPressed: currentIndex = Math.max(0, currentIndex - 1)
            Keys.onDownPressed: currentIndex = Math.min(items.length - 1, currentIndex + 1)
            Keys.onReturnPressed: items[currentIndex].run()
            Keys.onEnterPressed: items[currentIndex].run()
            Keys.onEscapePressed: root.showList()
            Keys.onLeftPressed: root.showList()

            StyledText {
                Layout.fillWidth: true
                Layout.bottomMargin: Look.gap.items
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.mutedForeground
                textFormat: Text.PlainText
                text: `${root.container?.image ?? ""} · ${Containers.busy[root.target] ?? root.container?.status ?? ""}`
            }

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
                        Layout.preferredWidth: Look.px(18)
                        horizontalAlignment: Text.AlignHCenter
                        icon: modelData.icon
                        color: modelData.destructive ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                    }
                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        color: modelData.destructive ? Theme.activePalette.destructive : Theme.activePalette.foreground
                        text: modelData.label
                    }
                }
            }
        }

        // Delete ---------------------------------------------------------

        FlexColumn {
            id: deleteForm
            visible: root.mode === "delete"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            // Made from a template: goes with the rest of its project, and
            // its data can go too.
            readonly property bool template: root.container?.template ?? false
            readonly property var others: !template ? [] : Containers.list
                .filter(c => c.project === root.container.project && c.id !== root.target).map(c => c.name)
            property bool data: false

            function confirm() {
                if (!template) { root.run("rm"); return }
                Containers.removeProject(root.target, data)
                root.showList()
            }

            onVisibleChanged: if (visible) { data = false; forceActiveFocus() }
            Keys.onEscapePressed: root.showList()
            Keys.onReturnPressed: confirm()
            Keys.onEnterPressed: confirm()

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: !deleteForm.template
                    ? "Delete this container? Files changed inside it are lost; its image and volumes stay."
                    : deleteForm.others.length > 0
                    ? `Delete this container and the others made with it (${deleteForm.others.join(", ")})?`
                    : "Delete this container?"
            }
            SettingRow {
                visible: deleteForm.template
                label: "Delete its data too"
                description: deleteForm.data ? "This can't be undone" : "Kept for a new one by the same name"

                Toggle {
                    checked: deleteForm.data
                    onToggled: checked => deleteForm.data = checked
                }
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
                    text: deleteForm.data ? "Delete with data" : "Delete"
                    onClicked: deleteForm.confirm()
                }
            }
        }

        // Templates ------------------------------------------------------

        TextField {
            id: templateSearch
            visible: root.mode === "templates"
            Layout.preferredWidth: root.listWidth
            fieldWidth: root.listWidth
            placeholder: "Search templates"
            onTextChanged: templateList.currentIndex = 0
            onAccepted: root.openTemplate(templateList.shown[templateList.currentIndex])

            Keys.onUpPressed: templateList.currentIndex = Math.max(0, templateList.currentIndex - 1)
            Keys.onDownPressed: templateList.currentIndex = Math.min(templateList.shown.length - 1, templateList.currentIndex + 1)
            Keys.onEscapePressed: root.showList()
        }

        Separator { visible: root.mode === "templates" }

        StyledText {
            visible: root.mode === "templates" && templateList.shown.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.activePalette.mutedForeground
            text: !ContainerTemplates.loaded ? "Loading…"
                : !ContainerTemplates.available ? "Templates need Docker Compose (the docker-compose package)"
                : "No matches"
        }

        ListView {
            id: templateList
            readonly property string query: templateSearch.text.trim().toLowerCase()
            readonly property var shown: ContainerTemplates.list
                .filter(t => `${t.name} ${t.key}`.toLowerCase().includes(query))

            visible: root.mode === "templates" && shown.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            model: ScriptModel { values: templateList.shown; objectProp: "key" }
            highlightMoveDuration: 0

            delegate: PickerRow {
                id: templateRow
                required property var modelData
                required property int index

                width: ListView.view.width
                active: index === templateList.currentIndex
                onClicked: root.openTemplate(modelData)
                onContainsMouseChanged: if (containsMouse) templateList.currentIndex = index

                FlexColumn {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    gap: Look.gap.label

                    StyledText {
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: templateRow.modelData.name
                    }
                    // Why it can't be used.
                    StyledText {
                        visible: templateRow.modelData.problem !== ""
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        size: "sm"
                        color: Theme.activePalette.destructive
                        textFormat: Text.PlainText
                        text: templateRow.modelData.problem
                    }
                }
            }
        }

        // Create ---------------------------------------------------------

        FlexColumn {
            id: createForm
            visible: root.mode === "create"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            property bool network: false
            property bool tried: false
            readonly property bool hasPort: (root.template?.port ?? 0) > 0
            readonly property bool hasPassword: (root.template?.password ?? "") !== ""
            readonly property string nameProblem: ContainerTemplates.nameProblem(newName.text.trim())
            readonly property string portProblem: hasPort ? ContainerTemplates.portProblem(newPort.text.trim()) : ""
            readonly property string passwordProblem: hasPassword
                ? ContainerTemplates.passwordProblem(newPassword.text, root.template, network) : ""
            readonly property string problem: nameProblem || portProblem || passwordProblem
            readonly property bool oldData: ContainerTemplates.dataProjects.includes(newName.text.trim())

            function save() {
                tried = true
                if (problem !== "") return
                ContainerTemplates.create(root.template, newName.text.trim(), Number(newPort.text), newPassword.text, network)
                newPassword.clear()
                root.showList()
            }

            onVisibleChanged: {
                if (!visible) return
                tried = false
                network = false
                newName.text = ContainerTemplates.freeName(root.template)
                newPort.text = hasPort ? String(ContainerTemplates.freePort(root.template)) : ""
                newPassword.text = root.template.password
                newName.focusInput()
            }
            Keys.onEscapePressed: root.back()

            SettingRow {
                label: "Name"
                TextField {
                    id: newName
                    invalid: createForm.tried && createForm.nameProblem !== ""
                    onAccepted: createForm.save()
                }
            }
            SettingRow {
                visible: createForm.hasPort
                label: "Port"
                TextField {
                    id: newPort
                    invalid: createForm.tried && createForm.portProblem !== ""
                    onAccepted: createForm.save()
                }
            }
            // Shown as typed: it's in the connection URL anyway.
            SettingRow {
                visible: createForm.hasPassword
                label: "Password"
                TextField {
                    id: newPassword
                    invalid: createForm.tried && createForm.passwordProblem !== ""
                    onAccepted: createForm.save()
                }
            }
            StyledText { text: "Reachable from" }
            SegmentedControl {
                model: ["This computer", "Network"]
                currentIndex: createForm.network ? 1 : 0
                onActivated: index => createForm.network = index === 1
            }
            StyledText {
                visible: createForm.network
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: "Anyone on your network can reach it: Docker's ports can bypass firewalls such as ufw."
                    + (createForm.hasPassword ? "" : " This template has no password.")
            }
            StyledText {
                readonly property string note: root.template?.note ?? ""
                visible: note !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.mutedForeground
                textFormat: Text.PlainText
                text: note
            }
            StyledText {
                visible: createForm.oldData
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: "There's data from an earlier one by this name, and it will be used."
                    + (createForm.hasPassword ? " A database keeps its old password, so enter that one." : "")
            }
            StyledText {
                visible: createForm.tried && createForm.problem !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: createForm.problem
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
                    text: "Create"
                    onClicked: createForm.save()
                }
            }
        }
    }
}
