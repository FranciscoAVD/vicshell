import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config

// Screen capture picker: freezes every screen and lets you choose what to
// capture, by dragging a region, clicking a window or clicking a screen.
// Opened through Capture.pick() (keybinds, the bar's capture popup, IPC);
// confirms into Capture.screenshot() or Capture.startRecording().
//
// Esc or right click cancels. All coordinates are global (Hyprland's
// layout), converted to and from each screen's window.
Scope {
    id: root

    // region | window | screen
    property string mode: "region"
    // The rect under the cursor (window/screen modes) or being dragged
    // (region mode), global; null for none.
    property var selection: null
    // Visible windows, topmost first: [{ x, y, width, height, title }]
    property var windows: []
    // Screens by name: { x, y, width, height }
    property var screenRects: ({})

    // qs ipc -p /usr/local/share/vicshell call capture <screenshot|screen|record|stop>
    IpcHandler {
        target: "capture"
        function screenshot(): void { Capture.pick("screenshot") }
        function screen(): void { Capture.screenshot(Hyprland.focusedMonitor?.name ?? null) }
        function record(): void { Capture.pick("record") }
        function stop(): void { Capture.stopRecording() }
    }

    Connections {
        target: Capture
        function onPickingChanged() {
            if (!Capture.picking) return
            root.selection = null
            root.windows = []
            clients.running = true
        }
    }

    // Windows on each monitor's visible workspace, from Hyprland.
    Process {
        id: clients
        command: ["sh", "-c", "hyprctl -j monitors; echo; echo '---'; hyprctl -j clients"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const [m, c] = this.text.split("\n---\n")
                    const monitors = JSON.parse(m)
                    const visible = new Set([].concat(...monitors.map(x => [x.activeWorkspace?.id, x.specialWorkspace?.id])))
                    const rects = {}
                    for (const x of monitors)
                        rects[x.name] = { x: x.x, y: x.y, width: x.width / x.scale, height: x.height / x.scale }
                    root.screenRects = rects
                    root.windows = JSON.parse(c)
                        .filter(w => w.mapped && !w.hidden && visible.has(w.workspace.id))
                        // Floating above tiled, then most recently focused first
                        .sort((a, b) => (b.floating - a.floating) || (a.focusHistoryID - b.focusHistoryID))
                        .map(w => ({ x: w.at[0], y: w.at[1], width: w.size[0], height: w.size[1], title: w.title }))
                } catch (e) {
                    console.warn("CaptureOverlay: couldn't read Hyprland's windows:", e)
                }
            }
        }
    }

    function windowAt(x, y) {
        return windows.find(w => x >= w.x && x < w.x + w.width && y >= w.y && y < w.y + w.height) ?? null
    }

    function cancel() { Capture.picking = false }

    // target: a rect, or a screen name. Closes the picker, then captures
    // once it's off screen.
    function confirm(target) {
        if (!target) return
        Capture.picking = false
        if (Capture.pickMode === "record") {
            recordLater.target = target
            recordLater.restart()
        } else {
            Capture.screenshot(target)
        }
    }
    Timer {
        id: recordLater
        property var target
        interval: 150
        onTriggered: Capture.startRecording(target)
    }

    LazyLoader {
        active: Capture.picking

        Variants {
            model: Quickshell.screens

            PanelWindow {
                id: win
                required property var modelData
                screen: modelData

                readonly property bool focused: modelData.name === (Hyprland.focusedMonitor?.name ?? Quickshell.screens[0].name)
                // This screen's place in the global layout
                readonly property real ox: modelData.x
                readonly property real oy: modelData.y

                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Overlay
                WlrLayershell.keyboardFocus: focused ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
                WlrLayershell.namespace: "vicshell-capture"
                color: "transparent"

                // The selection in this window's coordinates
                readonly property var local: root.selection
                    ? { x: root.selection.x - ox, y: root.selection.y - oy,
                        width: root.selection.width, height: root.selection.height }
                    : null

                // The frozen screen
                ScreencopyView {
                    anchors.fill: parent
                    captureSource: win.modelData
                    live: false
                }

                // Dim everything but the selection: four bands around it
                // (the whole screen when nothing is selected).
                Item {
                    id: dim
                    anchors.fill: parent
                    readonly property color shade: Qt.rgba(0, 0, 0, 0.45)
                    readonly property real l: win.local ? Math.max(0, win.local.x) : width
                    readonly property real t: win.local ? Math.max(0, win.local.y) : height
                    readonly property real r: win.local ? Math.min(width, win.local.x + win.local.width) : width
                    readonly property real b: win.local ? Math.min(height, win.local.y + win.local.height) : height
                    readonly property bool hit: win.local && r > l && b > t

                    Rectangle { color: dim.shade; x: 0; y: 0; width: dim.width; height: dim.hit ? dim.t : dim.height }
                    Rectangle { visible: dim.hit; color: dim.shade; x: 0; y: dim.b; width: dim.width; height: dim.height - dim.b }
                    Rectangle { visible: dim.hit; color: dim.shade; x: 0; y: dim.t; width: dim.l; height: dim.b - dim.t }
                    Rectangle { visible: dim.hit; color: dim.shade; x: dim.r; y: dim.t; width: dim.width - dim.r; height: dim.b - dim.t }
                }

                // Selection outline and its size
                Rectangle {
                    visible: dim.hit
                    x: win.local?.x ?? 0
                    y: win.local?.y ?? 0
                    width: win.local?.width ?? 0
                    height: win.local?.height ?? 0
                    color: "transparent"
                    border.width: Math.max(2, Look.borderWidth)
                    border.color: Theme.activePalette.ring

                    Box {
                        // Below the selection, or inside it at the bottom edge
                        x: 0
                        y: parent.y + parent.height + height + Look.spacing.sm < win.height
                            ? parent.height + Look.spacing.sm : parent.height - height - Look.spacing.sm
                        padding: Look.spacing.xs
                        radius: Look.radius.control
                        color: Theme.activePalette.popover
                        StyledText {
                            size: "sm"
                            text: root.selection ? `${Math.round(root.selection.width)} × ${Math.round(root.selection.height)}` : ""
                        }
                    }
                }

                // Pointer: drag (region), hover + click (window, screen)
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: root.mode === "region" ? Qt.CrossCursor : Qt.PointingHandCursor
                    property point start

                    function update(mx, my) {
                        const gx = mx + win.ox, gy = my + win.oy
                        if (root.mode === "window") root.selection = root.windowAt(gx, gy)
                        else if (root.mode === "screen") root.selection = root.screenRects[win.modelData.name]
                            ?? { x: win.ox, y: win.oy, width: win.width, height: win.height }
                        else if (pressed) root.selection = {
                            x: Math.min(start.x, gx), y: Math.min(start.y, gy),
                            width: Math.abs(gx - start.x), height: Math.abs(gy - start.y),
                        }
                    }

                    onPositionChanged: mouse => update(mouse.x, mouse.y)
                    onPressed: mouse => {
                        if (mouse.button === Qt.RightButton) { root.cancel(); return }
                        start = Qt.point(mouse.x + win.ox, mouse.y + win.oy)
                        if (root.mode === "region") root.selection = null
                    }
                    onReleased: mouse => {
                        if (mouse.button !== Qt.LeftButton) return
                        if (root.mode === "screen") root.confirm(win.modelData.name)
                        else if (root.mode === "window") root.confirm(root.selection)
                        // A drag (not a stray click) confirms the region
                        else if (root.selection && root.selection.width > 4 && root.selection.height > 4)
                            root.confirm(root.selection)
                    }
                    onExited: if (root.mode !== "region") root.selection = null
                }

                // Toolbar: what to pick, and screenshot or record
                Box {
                    visible: win.focused
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: Look.px(48)
                    color: Theme.activePalette.popover
                    border.width: Look.borderWidth
                    border.color: Theme.activePalette.border

                    focus: true
                    Keys.onEscapePressed: root.cancel()

                    FlexColumn {
                        gap: Look.gap.items

                        SegmentedControl {
                            Layout.preferredWidth: Look.px(300)
                            model: ["Region", "Window", "Screen"]
                            currentIndex: ["region", "window", "screen"].indexOf(root.mode)
                            onActivated: index => {
                                root.mode = ["region", "window", "screen"][index]
                                root.selection = null
                            }
                        }
                        SegmentedControl {
                            Layout.preferredWidth: Look.px(300)
                            model: ["Screenshot", "Record"]
                            currentIndex: Capture.pickMode === "record" ? 1 : 0
                            onActivated: index => Capture.pickMode = index === 1 ? "record" : "screenshot"
                        }
                        StyledText {
                            Layout.alignment: Qt.AlignHCenter
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: (root.mode === "region" ? "Drag to select" : root.mode === "window" ? "Click a window" : "Click a screen")
                                + " · Esc to cancel"
                        }
                    }
                }
            }
        }
    }
}
