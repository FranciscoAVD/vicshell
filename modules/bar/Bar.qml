import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.bar.components

// The bar, on the screen edge set in Settings.bar.position (top, bottom,
// left or right). Floating: a gap to the screen edges, rounded corners and
// a full border. Stuck: flush with the edge, square, with a border only on
// the side facing the windows. On left/right the groups stack vertically.
PanelWindow {
    id: bar

    signal openSettings()
    signal openLauncher()

    readonly property string position:
        ["top", "bottom", "left", "right"].includes(Settings.bar.position)
            ? Settings.bar.position : "bottom"
    readonly property bool vertical: position === "left" || position === "right"
    readonly property bool floating: Settings.bar.floating
    // Grows with the text size setting, so larger text still fits.
    readonly property int thickness: Math.round(42 * Theme.textScale)

    // The bar's own edge plus the two perpendicular ones.
    anchors {
        top: position !== "bottom"
        bottom: position !== "top"
        left: position !== "right"
        right: position !== "left"
    }
    color: "transparent"
    // Named for Hyprland's layer rules (blur behind the bar).
    WlrLayershell.namespace: "vicshell-bar"

    // Floating: the same gap to the screen edges as Hyprland's windows
    // (general:gaps_out). The bar stays hidden until that's been read, so it
    // never appears at a guessed gap first. Quickshell counts these margins
    // in the space Hyprland reserves for the bar.
    visible: HyprConfig.ready
    margins {
        top: floating && anchors.top ? HyprConfig.gapsOut.top : 0
        bottom: floating && anchors.bottom ? HyprConfig.gapsOut.bottom : 0
        left: floating && anchors.left ? HyprConfig.gapsOut.left : 0
        right: floating && anchors.right ? HyprConfig.gapsOut.right : 0
    }

    implicitHeight: vertical ? 0 : thickness
    implicitWidth: vertical ? thickness : 0

    Box {
        id: barBox
        anchors.fill: parent
        color: Theme.surface(Theme.activePalette.background)
        radius: bar.floating ? Look.radius.surface : 0
        border.width: bar.floating ? Look.borderWidth : 0
        border.color: Theme.activePalette.border

        // The side groups are placed with x/y rather than anchors: anchors
        // that switch with the orientation don't release cleanly when the
        // bar moves edge at runtime and leave the groups stuck.
        // Start of the bar: left (horizontal) or top (vertical).
        FlexStack {
            vertical: bar.vertical
            x: bar.vertical ? (parent.width - width) / 2 : 0
            y: bar.vertical ? 0 : (parent.height - height) / 2
            gap: Look.gap.group

            // Opens the app launcher.
            IconButton {
                icon: Icons.arch
                size: "lg"
                color: Theme.activePalette.primary
                onClicked: bar.openLauncher()
            }
            Workspaces { vertical: bar.vertical }

            // Widgets that sit here (open apps, the tray), each after a
            // divider
            Repeater {
                model: BarWidgets.all.filter(w => w.atStart)

                FlexStack {
                    id: startWidget
                    required property BarWidget modelData
                    visible: BarWidgets.onBar(modelData)
                    vertical: bar.vertical
                    gap: Look.gap.group

                    Separator {
                        vertical: !bar.vertical
                        Layout.fillWidth: false
                        Layout.fillHeight: false
                        Layout.preferredWidth: bar.vertical ? bar.thickness / 2 : Look.borderWidth
                        Layout.preferredHeight: bar.vertical ? Look.borderWidth : bar.thickness / 2
                    }
                    WidgetButton {
                        modelData: startWidget.modelData
                        onClicked: bar.togglePopup(bar.popups[modelData.key], subject)
                    }
                }
            }
        }

        // Anchored rather than in the side groups so it stays centred on
        // the bar regardless of how long Workspaces gets.
        FlexStack {
            vertical: bar.vertical
            anchors.centerIn: parent
            gap: Look.gap.group

            ClockIcons {
                vertical: bar.vertical
                onCalendarClicked: bar.togglePopup(bar.popups.calendar)
            }
            CurrentDate { vertical: bar.vertical }
            Clock { vertical: bar.vertical }
        }

        // End of the bar: right (horizontal) or bottom (vertical). Three
        // groups, the widgets, settings, then power, with dividers between.
        FlexStack {
            vertical: bar.vertical
            x: bar.vertical ? (parent.width - width) / 2 : parent.width - width
            y: bar.vertical ? parent.height - height : (parent.height - height) / 2
            gap: Look.gap.section

            // Widgets: those on the bar, then the widgets button
            FlexStack {
                vertical: bar.vertical
                gap: Look.gap.group

                // Each widget's button, from BarWidgets, unless it's in
                // the drawer (or turned off).
                Repeater {
                    model: BarWidgets.all.filter(w => !w.fixed && !w.atStart)
                    WidgetButton { onClicked: bar.togglePopup(bar.popups[modelData.key], subject) }
                }
                // Opens the widget launcher, which lists every widget,
                // including those in the drawer (not on the bar).
                IconButton {
                    visible: BarWidgets.drawerCount > 0
                    icon: Icons.drawer
                    onClicked: {
                        bar.togglePopup(null)
                        Ui.widgetLauncherOpen = true
                    }
                }
            }

            Separator {
                vertical: !bar.vertical
                Layout.fillWidth: false
                Layout.fillHeight: false
                Layout.preferredWidth: bar.vertical ? bar.thickness / 2 : Look.borderWidth
                Layout.preferredHeight: bar.vertical ? Look.borderWidth : bar.thickness / 2
            }

            // Settings
            IconButton {
                icon: Icons.gear
                onClicked: bar.openSettings()
            }

            // A short divider between the two groups, across the bar
            Separator {
                vertical: !bar.vertical
                Layout.fillWidth: false
                Layout.fillHeight: false
                Layout.preferredWidth: bar.vertical ? bar.thickness / 2 : Look.borderWidth
                Layout.preferredHeight: bar.vertical ? Look.borderWidth : bar.thickness / 2
            }

            // Power
            FlexStack {
                vertical: bar.vertical
                gap: Look.gap.group

                IconButton {
                    icon: Icons.power
                    onClicked: {
                        bar.togglePopup(null)
                        Ui.powerMenuOpen = true
                    }
                }
            }
        }
    }

    // Stuck: a border only on the side facing the windows.
    Rectangle {
        visible: !bar.floating
        color: Theme.activePalette.border
        width: bar.vertical ? Look.borderWidth : parent.width
        height: bar.vertical ? parent.height : Look.borderWidth
        x: bar.position === "left" ? parent.width - width : 0
        y: bar.position === "top" ? parent.height - height : 0
    }

    // Each widget's popup, by key, made from BarWidgets. They anchor to the
    // bar (not the button) and open on the side away from its screen edge:
    // the calendar centred along the bar, the others lined up with the end
    // of it that they're at.
    property var popups: ({})
    Component.onCompleted: {
        const made = {}
        for (const w of BarWidgets.all) {
            // Parented to barBox: a popup parented to the bar window itself
            // crashes Quickshell on load.
            const p = w.popup.createObject(barBox, { anchorItem: barBox,
                align: w.fixed ? "center" : w.atStart ? "start" : "end" })
            p.edge = Qt.binding(() => bar.position)
            made[w.key] = p
        }
        popups = made
    }

    // Ui.openWidget(key): open (not toggle) that widget's popup.
    Connections {
        target: Ui
        function onOpenWidget(key) {
            const popup = bar.popups[key]
            if (popup && !popup.visible) bar.togglePopup(popup)
        }
    }

    // Only one bar popup open at a time.
    function togglePopup(popup, subject = null) {
        for (const p of Object.values(popups))
            if (p !== popup) p.visible = false
        popup?.toggle(subject)
    }
}
