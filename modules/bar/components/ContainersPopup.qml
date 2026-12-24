import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Popup from the bar's containers button: Docker's containers, running ones
// first, with search. Each row starts or stops its container; picking one
// opens its actions: open its ports in the browser, logs and a shell (in a
// terminal), restart, pause, delete. Those replace the list until done; Esc
// goes back.
//
// Keys in the list: type to search, Up/Down to move, Enter or Right for
// actions, Esc to close.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // list | actions | delete
    property string mode: "list"
    // The container (its id) the actions are for.
    property string target: ""
    readonly property var container: Containers.byId[target] ?? null
    // Gone, e.g. deleted from a terminal.
    onContainerChanged: if (container === null && mode !== "list") showList()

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
                onClicked: root.showList()
            }
            StyledText {
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.bold: true
                textFormat: Text.PlainText
                text: root.mode === "list" ? "Containers" : root.container?.name ?? ""
            }
            StyledText {
                visible: root.mode === "list" && Containers.list.length > 0
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: `${Containers.running} of ${Containers.list.length} running`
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
            visible: root.mode === "list" && root.shown.length === 0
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
                : Containers.list.length === 0 ? "No containers"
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
            readonly property bool busy: root.target in Containers.busy

            readonly property var items: {
                const up = state === "running"
                const item = (icon, label, run, destructive = false) => ({ icon, label, run, destructive })
                const result = []
                if (up) for (const link of links.split(" ").filter(l => l !== ""))
                    result.push(item(Icons.globe, `Open ${link}`, () => root.leave(() => Containers.openLink(link))))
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
            visible: root.mode === "delete"
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            onVisibleChanged: if (visible) forceActiveFocus()
            Keys.onEscapePressed: root.showList()
            Keys.onReturnPressed: root.run("rm")
            Keys.onEnterPressed: root.run("rm")

            StyledText {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                text: "Delete this container? Files changed inside it are lost; its image and volumes stay."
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
                    text: "Delete"
                    onClicked: root.run("rm")
                }
            }
        }
    }
}
