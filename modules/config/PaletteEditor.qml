import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Palette editor window, opened from Appearance > Theme > Edit. Edits any
// palette in palettes.json (starting on the one in use, without switching
// the shell to the others): name, wallpaper and every colour, plus
// duplicate and delete. Edits go to a draft, previewed across the shell;
// Save writes it, Cancel or closing the window discards it.
Scope {
    id: root

    // qs ipc -c vicshell call palettes toggle
    IpcHandler {
        target: "palettes"
        function toggle(): void { Ui.paletteEditorOpen = !Ui.paletteEditorOpen }
    }

    // The colour variables in groups, as shown.
    readonly property var groups: [
        { title: "Base", keys: ["background", "foreground"] },
        { title: "Surfaces", keys: ["card", "card-foreground", "popover", "popover-foreground"] },
        { title: "Brand", keys: ["primary", "primary-foreground", "secondary", "secondary-foreground",
                                 "accent", "accent-foreground"] },
        { title: "States", keys: ["muted", "muted-foreground", "destructive"] },
        { title: "Lines", keys: ["border", "input", "ring"] },
        { title: "Charts", keys: ["chart-1", "chart-2", "chart-3", "chart-4", "chart-5"] },
        { title: "Sidebar", keys: ["sidebar", "sidebar-foreground", "sidebar-primary",
                                   "sidebar-primary-foreground", "sidebar-accent",
                                   "sidebar-accent-foreground", "sidebar-border", "sidebar-ring"] },
    ]

    function isHex(text) { return /^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(text.trim()) }

    // WCAG contrast ratio of two colours, e.g. 4.8.
    function contrast(a, b) {
        const lum = hex => {
            const c = Qt.darker(hex, 1)
            const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
            return 0.2126 * f(c.r) + 0.7152 * f(c.g) + 0.0722 * f(c.b)
        }
        const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p)
        return (x + 0.05) / (y + 0.05)
    }

    LazyLoader {
        active: Ui.paletteEditorOpen

        FloatingWindow {
            id: window
            visible: true
            onClosed: Ui.paletteEditorOpen = false
            title: "vicshell palettes"
            color: "transparent"
            implicitWidth: Look.px(560)
            implicitHeight: Look.px(640)

            // As in ConfigWindow: Hyprland ignores later size requests, so
            // follow text size changes by resizing through it.
            Connections {
                target: Theme
                function onTextScaleChanged() { resize.running = true }
            }
            Process {
                id: resize
                readonly property string target: `window = 'title:^${window.title}$'`
                command: ["hyprctl", "eval",
                    `hl.dispatch(hl.dsp.window.resize({ x = ${window.implicitWidth}, y = ${window.implicitHeight}, ${target} }));`
                    + ` hl.dispatch(hl.dsp.window.center({ ${target} }))`]
            }

            // A draft of every palette: edits change only this, previewed
            // across the shell, until Save writes it to palettes.json. Cancel
            // or closing the window throws it away.
            // Follows the file until the first edit (assigning ends the binding).
            property var draft: JSON.parse(JSON.stringify(Theme.rawPalettes))
            // The palette in use and the one being edited, by their names in
            // the draft. Choosing one to edit doesn't switch the shell to it.
            // Bound to the saved choice, not Theme.activePalette, which
            // previewing changes.
            property string inUse: savedInUse
            property string editing: savedInUse

            readonly property var palette: draft.find(p => p.name === editing) ?? draft[0]
            readonly property string paletteName: palette.name

            // The saved palette in use, as Theme picks it.
            readonly property string savedInUse:
                (Theme.rawPalettes.find(p => p.name === Settings.appearance.palette) ?? Theme.rawPalettes[0]).name
            readonly property bool dirty:
                inUse !== savedInUse || JSON.stringify(draft) !== JSON.stringify(Theme.rawPalettes)

            function preview() { if (draft.length > 0) Theme.preview(draft, inUse) }
            onDraftChanged: preview()
            onInUseChanged: preview()
            Component.onDestruction: Theme.endPreview()

            onPaletteNameChanged: {
                nameField.text = paletteName
                deleteButton.confirming = false
            }

            function save() {
                if (draft.length === 0) return
                Theme.savePalettes(JSON.parse(JSON.stringify(draft)))
                Settings.appearance.palette = inUse
            }

            function cancel() {
                Theme.endPreview()
                Ui.paletteEditorOpen = false
            }

            // Draft edits ----------------------------------------------------

            // Replace the edited palette with `change` applied to a copy.
            function change(fn) {
                draft = draft.map(p => p.name !== paletteName ? p : fn(JSON.parse(JSON.stringify(p))))
            }

            function setColor(key, hex) {
                change(p => { p.colors = p.colors || {}; p.colors[key] = hex; return p })
            }

            // genre: a folder in Theme.wallpapersDir; empty for none. A new
            // genre drops the wallpaper, which was a file in the old one.
            function setGenre(genre) {
                change(p => {
                    if (genre === (p.genre ?? "")) return p
                    if (genre) p.genre = genre; else delete p.genre
                    delete p.wallpaper
                    return p
                })
            }
            // file: a name in the palette's genre folder; empty for none.
            function setWallpaper(file) {
                change(p => { if (file) p.wallpaper = file; else delete p.wallpaper; return p })
            }

            function canRename(newName) {
                newName = newName.trim()
                return newName !== "" && (newName === paletteName || !draft.some(p => p.name === newName))
            }

            function rename(newName) {
                newName = newName.trim()
                const old = paletteName
                if (newName === old || !canRename(newName)) return
                change(p => { p.name = newName; return p })
                if (inUse === old) inUse = newName
                editing = newName
            }

            // A copy named "X copy" (or "X copy 2", …) right after it, then
            // edit that.
            function duplicate() {
                const i = draft.findIndex(p => p.name === paletteName)
                let copy = `${paletteName} copy`
                for (let n = 2; draft.some(p => p.name === copy); n++) copy = `${paletteName} copy ${n}`
                const p = JSON.parse(JSON.stringify(draft[i]))
                p.name = copy
                const list = draft.slice()
                list.splice(i + 1, 0, p)
                draft = list
                editing = copy
            }

            // Keeps at least one palette; the editor, and the shell if it was
            // using it, move to its neighbour.
            function remove() {
                const i = draft.findIndex(p => p.name === paletteName)
                if (i < 0 || draft.length < 2) return
                const next = (draft[i + 1] ?? draft[i - 1]).name
                if (inUse === paletteName) inUse = next
                draft = draft.filter((p, k) => k !== i)
                editing = next
            }

            // A colour, falling back to the built-in value the shell uses
            // when the palette leaves it out.
            function colorOf(key) {
                return palette.colors?.[key] ?? Theme.fallbackPalette.colors[key]
            }

            // Genres (folders in the wallpapers folder), then the wallpaper
            // files in the palette's genre.
            FolderListModel {
                id: genres
                folder: "file://" + Theme.wallpapersDir
                showFiles: false
                showDotAndDotDot: false
            }
            readonly property var genreNames: {
                const names = []
                for (let i = 0; i < genres.count; i++) names.push(genres.get(i, "fileName"))
                return names
            }
            readonly property string genreDir: Theme.wallpapersDir + (palette.genre ? "/" + palette.genre : "")
            FolderListModel {
                id: wallpapers
                folder: "file://" + window.genreDir
                nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp"]
                showDirs: false
            }
            readonly property var wallpaperFiles: {
                const files = []
                for (let i = 0; i < wallpapers.count; i++) files.push(wallpapers.get(i, "fileName"))
                return files
            }

            Box {
                anchors.fill: parent
                padding: Look.spacing.none
                radius: 0
                color: Theme.surface(Theme.activePalette.background)

                ColumnLayout {
                    anchors.fill: parent
                    spacing: 0

                    Flickable {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentHeight: content.implicitHeight + Look.padding.surface * 2
                        boundsBehavior: Flickable.StopAtBounds

                        FlexColumn {
                            id: content
                            x: Look.padding.surface
                            y: Look.padding.surface
                            width: parent.width - Look.padding.surface * 2
                            gap: Look.gap.section

                            SettingsGroup {
                                icon: Icons.palette
                                title: "Palette"

                                SettingRow {
                                    label: "Editing"
                                    Select {
                                        model: window.draft
                                        currentIndex: window.draft.findIndex(p => p.name === window.paletteName)
                                        onActivated: index => window.editing = window.draft[index].name
                                    }
                                    Button {
                                        text: window.paletteName === window.inUse ? "In use" : "Use"
                                        enabled: window.paletteName !== window.inUse
                                        onClicked: window.inUse = window.paletteName
                                    }
                                }
                                SettingRow {
                                    label: "Name"
                                    TextField {
                                        id: nameField
                                        text: window.paletteName
                                        invalid: !window.canRename(text)
                                        onEditingFinished: {
                                            if (window.canRename(text)) window.rename(text)
                                            else text = window.paletteName
                                        }
                                    }
                                }
                                SettingRow {
                                    label: "Genre"
                                    description: "A folder in " + Theme.wallpapersDir.replace(Quickshell.env("HOME"), "~")
                                    OptionSelect {
                                        options: [{ value: "", label: "None" }]
                                            .concat(window.genreNames.map(g => ({ value: g, label: g })))
                                        value: window.palette.genre ?? ""
                                        onPicked: value => window.setGenre(value)
                                    }
                                }
                                SettingRow {
                                    label: "Wallpaper"
                                    description: "From " + window.genreDir.replace(Quickshell.env("HOME"), "~")
                                    OptionSelect {
                                        options: [{ value: "", label: "None" }]
                                            .concat(window.wallpaperFiles.map(f => ({ value: f, label: f })))
                                        value: window.palette.wallpaper ?? ""
                                        onPicked: value => window.setWallpaper(value)
                                    }
                                }
                                FlexRow {
                                    Layout.alignment: Qt.AlignRight
                                    gap: Look.gap.items

                                    Button {
                                        text: "Duplicate"
                                        onClicked: window.duplicate()
                                    }
                                    Button {
                                        id: deleteButton
                                        // Two clicks: Delete, then Confirm delete.
                                        property bool confirming: false
                                        variant: "destructive"
                                        text: confirming ? "Confirm delete" : "Delete"
                                        enabled: window.draft.length > 1
                                        onClicked: {
                                            if (!confirming) { confirming = true; return }
                                            confirming = false
                                            window.remove()
                                        }
                                        Timer {
                                            running: deleteButton.confirming
                                            interval: 4000
                                            onTriggered: deleteButton.confirming = false
                                        }
                                    }
                                }
                            }

                            Repeater {
                                model: root.groups

                                SettingsGroup {
                                    required property var modelData
                                    icon: Icons.palette
                                    title: modelData.title

                                    // One colour variable: name, contrast (text
                                    // colours, against what they sit on), swatch
                                    // and hex field.
                                    Repeater {
                                        model: modelData.keys

                                        FlexRow {
                                            id: row
                                            required property string modelData
                                            readonly property string key: modelData
                                            readonly property string value: window.colorOf(key)
                                            // "card-foreground" sits on "card"; "foreground" on "background".
                                            readonly property string base:
                                                key === "foreground" ? "background"
                                                : key.endsWith("-foreground") ? key.slice(0, -"-foreground".length) : ""
                                            readonly property real ratio: base ? root.contrast(value, window.colorOf(base)) : 0
                                            // Typing breaks the field's binding; keep it in step.
                                            onValueChanged: hex.text = value

                                            Layout.fillWidth: true
                                            gap: Look.gap.group

                                            StyledText { Layout.fillWidth: true; text: row.key }
                                            StyledText {
                                                visible: row.base !== ""
                                                size: "sm"
                                                color: row.ratio < 4.5 ? Theme.activePalette.destructive : Theme.activePalette.mutedForeground
                                                text: `${row.ratio.toFixed(1)}:1`
                                            }
                                            Rectangle {
                                                implicitWidth: Look.px(28)
                                                implicitHeight: hex.implicitHeight
                                                radius: Look.radius.control
                                                color: row.value
                                                border.width: Look.borderWidth
                                                border.color: Theme.activePalette.input
                                            }
                                            TextField {
                                                id: hex
                                                fieldWidth: Look.px(100)
                                                text: row.value
                                                invalid: !root.isHex(text)
                                                onEditingFinished: {
                                                    const t = text.trim().toLowerCase()
                                                    if (root.isHex(t) && t !== row.value) window.setColor(row.key, t)
                                                    else text = row.value
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Separator { Layout.fillWidth: true }

                    // Footer: whether there's anything to save, Cancel and Save
                    FlexRow {
                        Layout.fillWidth: true
                        Layout.margins: Look.padding.surface
                        gap: Look.gap.items

                        StyledText {
                            Layout.fillWidth: true
                            size: "sm"
                            color: Theme.activePalette.mutedForeground
                            text: window.dirty ? "Unsaved changes (previewing)" : "No changes"
                        }
                        Button {
                            text: "Cancel"
                            onClicked: window.cancel()
                        }
                        Button {
                            variant: "primary"
                            text: "Save"
                            enabled: window.dirty
                            onClicked: window.save()
                        }
                    }
                }
            }
        }
    }
}
