import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.components
import qs.config

// Popup for the apps in the system tray. From an app's icon on the bar, it's
// just that app's menu (`subject`), with no list to go back to. From the
// drawer or IPC, it starts with a list of the apps: picking one opens its
// menu, which replaces the list, as do submenus. An app isn't asked to
// activate (a click on its icon) unless it has no menu: many take that and do
// nothing, and there's no telling which.
//
// Keys: Up/Down to move, Enter to pick, Right for the menu or a submenu,
// Left or Esc to go back.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(300)
    readonly property var apps: Tray.items

    // The app whose menu is open, if any, and an opener for each menu down to
    // the one shown. A menu's entries go away with its opener, so those above
    // are kept while a submenu is open.
    property var target: null
    property var menus: []
    readonly property var menu: menus[menus.length - 1] ?? null
    // It quit.
    onAppsChanged: {
        if (!target || apps.includes(target)) return
        if (subject) visible = false
        else showList()
    }

    // qs ipc -p /usr/local/share/vicshell call tray toggle
    IpcHandler {
        target: "tray"
        function toggle(): void { root.toggle() }
    }

    onVisibleChanged: {
        showList()
        if (!visible) return
        list.currentIndex = 0
        if (subject) openMenu(subject)
    }

    Component { id: opener; QsMenuOpener { property string title } }

    function nameOf(app) { return app?.title || app?.tooltipTitle || app?.id || "" }

    function showList() {
        const old = menus
        target = null
        menus = []
        old.forEach(m => m.destroy())
        list.forceActiveFocus()
    }
    function pushMenu(handle, title) {
        menus = menus.concat([opener.createObject(root, { menu: handle, title })])
        entries.currentIndex = -1
        entries.forceActiveFocus()
    }
    function openMenu(app) {
        if (!app?.hasMenu) return
        target = app
        pushMenu(app.menu, nameOf(app))
    }
    function back() {
        if (menus.length < 2) {
            if (subject) visible = false
            else showList()
            return
        }
        const last = menu
        menus = menus.slice(0, -1)
        last.destroy()
        entries.currentIndex = -1
    }
    function pick(app) {
        if (!app) return
        if (app.hasMenu) { openMenu(app); return }
        root.visible = false
        app.activate()
    }
    function usable(entry) { return !!entry && !entry.isSeparator && entry.enabled }
    function choose(entry) {
        if (!usable(entry)) return
        if (entry.hasChildren) { pushMenu(entry, entry.text); return }
        entry.triggered()
        root.visible = false
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: a back arrow in the menus, and the title
        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            BoxIconButton {
                visible: root.menus.length > (root.subject ? 1 : 0)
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
                text: root.menu?.title ?? "Tray"
            }
        }

        StyledText {
            visible: root.menu === null && root.apps.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            color: Theme.activePalette.mutedForeground
            text: "Nothing in the tray"
        }

        // Apps -----------------------------------------------------------

        ListView {
            id: list
            visible: root.menu === null && root.apps.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            model: ScriptModel { values: root.apps }

            Keys.onReturnPressed: root.pick(root.apps[currentIndex])
            Keys.onEnterPressed: root.pick(root.apps[currentIndex])
            Keys.onRightPressed: root.openMenu(root.apps[currentIndex])

            delegate: PickerRow {
                id: row
                required property var modelData
                required property int index

                width: ListView.view.width
                activeFocusOnTab: false
                active: index === list.currentIndex
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: root.pick(modelData)
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                AppIcon {
                    Layout.margins: Look.padding.control
                    source: row.modelData.icon
                }
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                    color: Tray.needsAttention(row.modelData)
                        ? Theme.activePalette.primary : Theme.activePalette.foreground
                    text: root.nameOf(row.modelData)
                }
                Icon {
                    visible: row.modelData.hasMenu
                    Layout.rightMargin: Look.padding.control
                    icon: Icons.chevronRight
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                }
            }
        }

        // Menu -----------------------------------------------------------

        ListView {
            id: entries
            readonly property var items: root.menu?.children.values ?? []

            // The next entry that can be picked, past separators.
            function move(step) {
                for (let i = currentIndex + step; i >= 0 && i < items.length; i += step)
                    if (root.usable(items[i])) { currentIndex = i; return }
            }

            visible: root.menu !== null
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            highlightMoveDuration: 0
            keyNavigationEnabled: false
            model: ScriptModel { values: entries.items }

            Keys.onUpPressed: move(-1)
            Keys.onDownPressed: move(1)
            Keys.onReturnPressed: root.choose(items[currentIndex])
            Keys.onEnterPressed: root.choose(items[currentIndex])
            Keys.onRightPressed: if (items[currentIndex]?.hasChildren) root.choose(items[currentIndex])
            Keys.onLeftPressed: root.back()
            Keys.onEscapePressed: root.back()

            delegate: Item {
                id: entry
                required property var modelData
                required property int index

                width: ListView.view.width
                implicitHeight: modelData.isSeparator ? Look.spacing.sm * 2 + Look.borderWidth : entryRow.implicitHeight

                Separator {
                    visible: entry.modelData.isSeparator
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                }
                PickerRow {
                    id: entryRow
                    visible: !entry.modelData.isSeparator
                    anchors.fill: parent
                    enabled: root.usable(entry.modelData)
                    opacity: enabled ? 1 : 0.6
                    activeFocusOnTab: false
                    active: entry.index === entries.currentIndex
                    onContainsMouseChanged: if (containsMouse) entries.currentIndex = entry.index
                    onClicked: root.choose(entry.modelData)

                    // Ticked or not, for entries that are switches or choices
                    Icon {
                        visible: entry.modelData.buttonType !== QsMenuButtonType.None
                        Layout.leftMargin: Look.padding.control
                        icon: entry.modelData.checkState === Qt.Checked ? Icons.dot : Icons.dotOutline
                        size: "sm"
                        color: entry.modelData.checkState === Qt.Checked
                            ? Theme.activePalette.primary : Theme.activePalette.mutedForeground
                    }
                    AppIcon {
                        Layout.leftMargin: Look.padding.control
                        source: entry.modelData.icon
                    }
                    StyledText {
                        Layout.fillWidth: true
                        Layout.margins: Look.padding.control
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: entry.modelData.text
                    }
                    Icon {
                        visible: entry.modelData.hasChildren
                        Layout.rightMargin: Look.padding.control
                        icon: Icons.chevronRight
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                    }
                }
            }
        }
    }
}
