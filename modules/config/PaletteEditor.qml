import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io
import qs.components
import qs.components.settings
import qs.config

// Palette editor window, opened from Appearance > Theme (the pencil). Edits
// any of your palettes (see Theme; starting on the one in use, without
// switching the shell to the others): name, genre, wallpaper and every
// colour, plus duplicate and delete. Edits go to a draft, previewed across
// the shell; Save writes it, Cancel or closing the window discards it.
// New palettes have their own window (NewPalette).
Scope {
    id: root

    // qs ipc -p /usr/local/share/vicshell call palettes toggle | create
    IpcHandler {
        target: "palettes"
        function toggle(): void { Ui.paletteEditorOpen = !Ui.paletteEditorOpen }
        function create(): void { Ui.newPaletteOpen = true }
    }

    LazyLoader {
        active: Ui.paletteEditorOpen

        PaletteWindow {
            id: window
            title: "vicshell palettes"
            status: dirty ? "Unsaved changes (previewing)" : "No changes"
            canSave: dirty
            onSaved: save()
            onCancelled: cancel()
            onClosed: Ui.paletteEditorOpen = false

            // A draft of every palette: edits change only this, previewed
            // across the shell, until Save writes it to your palettes.json. Cancel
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
            // Its full name ("Berserk Red"), and its name within its genre ("Red").
            readonly property string paletteName: palette.name
            readonly property string shortName: Theme.shortName(palette)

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
                nameField.text = shortName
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

            // genre: a folder in Theme.wallpapersDir. A new
            // genre drops the wallpaper, which was a file in the old one, and
            // renames the palette into it ("Berserk Red" to "Nature Red"), with
            // a number if that genre has a palette by its name already.
            function setGenre(genre) {
                if (genre === "" || genre === palette.genre) return
                const old = paletteName
                let name = Theme.fullName(genre, shortName)
                for (let n = 2; draft.some(p => p.name === name); n++)
                    name = Theme.fullName(genre, `${shortName} ${n}`)
                change(p => {
                    p.genre = genre
                    p.name = name
                    delete p.wallpaper
                    return p
                })
                if (inUse === old) inUse = name
                editing = name
            }
            // file: a name in the palette's genre folder; empty for none.
            function setWallpaper(file) {
                change(p => { if (file) p.wallpaper = file; else delete p.wallpaper; return p })
            }

            // newShort: the name within the genre, e.g. "Red".
            function canRename(newShort) {
                if (newShort.trim() === "") return false
                const newName = Theme.fullName(palette.genre, newShort.trim())
                return newName === paletteName || Theme.paletteNameProblem(newName, draft) === ""
            }

            function rename(newShort) {
                const newName = Theme.fullName(palette.genre, newShort.trim())
                const old = paletteName
                if (newName === old || !canRename(newShort)) return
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
                        text: window.shortName
                        invalid: !window.canRename(text)
                        onEditingFinished: {
                            if (window.canRename(text)) window.rename(text)
                            else text = window.shortName
                        }
                    }
                }
                SettingRow {
                    label: "Genre"
                    description: "A folder in " + Theme.wallpapersDir.replace(Quickshell.env("HOME"), "~")
                    OptionSelect {
                        // Every palette is in a genre.
                        options: window.genreNames.map(g => ({ value: g, label: g }))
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
                WallpaperPreview {
                    source: Theme.wallpaperUrl(window.palette)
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

            PaletteColors {
                colors: window.palette.colors ?? {}
                onColorEdited: (key, hex) => window.setColor(key, hex)
            }
        }
    }
}
