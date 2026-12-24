import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Popup with the open windows: one app's, from its icon on the bar, or all
// of them, from the drawer or IPC, with the workspace each is on. Picking one
// goes to it; its × closes it.
//
// Keys: Up/Down to move, Enter to pick, Delete to close the window, Esc to
// close the popup.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)
    // subject is an app's id, or null for every window.
    readonly property var windows: subject === null ? Windows.all : Windows.app(subject)?.windows ?? []
    // Rows the list has room for. Closing a window shrinks it smoothly.
    steady: true
    property int rows: 0
    property bool shrinking: false
    readonly property int shrinkTime: 150
    onWindowsChanged: {
        if (!visible) return
        // Its last window closed.
        if (subject !== null && windows.length === 0) visible = false
        else {
            shrinking = windows.length < rows
            rows = windows.length
        }
    }

    // qs ipc -p /usr/local/share/vicshell call windows toggle
    IpcHandler {
        target: "windows"
        function toggle(): void { root.toggle() }
    }

    onVisibleChanged: {
        if (!visible) return
        shrinking = false
        rows = windows.length
        list.currentIndex = Math.max(0, windows.findIndex(w => w.activated))
        list.forceActiveFocus()
    }

    function pick(w) {
        if (!w) return
        root.visible = false
        Windows.focus(w)
    }

    FlexColumn {
        gap: Look.gap.group

        StyledText {
            Layout.preferredWidth: root.listWidth
            elide: Text.ElideRight
            font.bold: true
            textFormat: Text.PlainText
            text: root.subject === null ? "Open windows" : Windows.app(root.subject)?.name ?? ""
        }

        StyledText {
            visible: root.windows.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            color: Theme.activePalette.mutedForeground
            text: "No open windows"
        }

        ListView {
            id: list
            visible: root.windows.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(root.rows * (rowHeight + spacing) - spacing, Look.px(420))
            property real rowHeight: 0
            // Together, so that the rows don't jump.
            Behavior on Layout.preferredHeight {
                enabled: root.shrinking
                NumberAnimation { duration: root.shrinkTime; easing.type: Easing.OutCubic }
            }
            displaced: Transition {
                NumberAnimation { property: "y"; duration: root.shrinkTime; easing.type: Easing.OutCubic }
            }
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: ScriptModel { values: root.windows }

            Keys.onReturnPressed: root.pick(root.windows[currentIndex])
            Keys.onEnterPressed: root.pick(root.windows[currentIndex])
            Keys.onDeletePressed: root.windows[currentIndex]?.close()

            delegate: PickerRow {
                id: row
                required property var modelData
                required property int index

                width: ListView.view.width
                onHeightChanged: list.rowHeight = height
                activeFocusOnTab: false
                active: index === list.currentIndex
                onClicked: root.pick(modelData)
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                AppIcon {
                    Layout.leftMargin: Look.padding.control
                    source: Windows.app(row.modelData?.appId)?.icon ?? ""
                }
                StyledText {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    text: row.modelData?.title || row.modelData?.appId || ""
                }
                StyledText {
                    // Kept while the window closes: Hyprland drops it a moment
                    // before its row goes.
                    property string workspace
                    readonly property string current: Windows.workspace(row.modelData)
                    onCurrentChanged: if (current !== "") workspace = current
                    visible: workspace !== ""
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    textFormat: Text.PlainText
                    text: `Workspace ${workspace}`
                }
                BoxIconButton {
                    Layout.rightMargin: Look.spacing.xs
                    opacity: row.active || containsMouse ? 1 : 0
                    icon: Icons.close
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: row.modelData.close()
                }
            }
        }
    }
}
