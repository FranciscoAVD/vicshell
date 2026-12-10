import QtQuick
import QtQuick.Layouts
import Qt.labs.folderlistmodel
import Quickshell
import qs.components
import qs.components.settings
import qs.config

// New palette window, opened from Appearance > Theme (the +): a genre, a
// name and every colour, starting from the theme in use. Previewed across
// the shell while open. Save adds it to palettes.json (and gives a new
// genre its wallpaper folder) and switches to it; Cancel or closing the
// window discards it.
Scope {
    LazyLoader {
        active: Ui.newPaletteOpen

        PaletteWindow {
            id: window
            title: "vicshell new palette"
            status: problem || "Previewing"
            canSave: problem === ""
            onSaved: save()
            onCancelled: discard()
            onClosed: Ui.newPaletteOpen = false
            Component.onDestruction: Theme.endPreview()

            // The theme in use when the window opened, with every colour
            // filled in (the built-in ones where it leaves them out).
            property var start: Theme.rawPalettes.find(p => p.name === Theme.activePalette.name) ?? Theme.fallbackPalette
            // The genre (every palette has one): a folder picked from the
            // wallpapers folder, or a new one typed in (whose folder is made on
            // Save). "/new" in the dropdown (no genre has a slash) is "New
            // genre…". Starts on the theme in use's genre, else the first
            // folder, else a new genre.
            property bool newGenre: false
            property string pickedGenre: start.genre ?? ""
            readonly property string genre: newGenre || noGenres ? genreField.text.trim() : (pickedGenre || genreFolders[0] || "")
            readonly property bool noGenres: !pickedGenre && genreFolders.length === 0
            property string name: ""
            property var colors: Object.assign({}, Theme.fallbackPalette.colors, start.colors ?? {})
            Component.onCompleted: {
                // Fixed from here on: previewing changes the active palette.
                start = start
                nameField.focusInput()
            }

            readonly property string fullName: Theme.fullName(genre.trim(), name.trim())
            readonly property string problem:
                (genre === "" ? (newGenre || noGenres ? "Name the new genre" : "Pick a genre")
                 : newGenre && genreFolders.includes(genre) ? "That genre exists: pick it from the list"
                 : Theme.genreProblem(genre))
                || (name.trim() === "" ? "Give it a name" : Theme.paletteNameProblem(fullName))
            readonly property var palette: {
                const p = { name: fullName, colors: colors }
                if (genre) p.genre = genre
                return p
            }
            // After its genre's last palette, or at the end.
            readonly property var list: {
                const list = Theme.rawPalettes.slice()
                const last = list.map(p => p.genre ?? "").lastIndexOf(palette.genre ?? "")
                list.splice(last >= 0 ? last + 1 : list.length, 0, palette)
                return list
            }

            // Preview while it's valid; otherwise show what's saved.
            onListChanged: {
                if (problem === "") Theme.preview(list, fullName)
                else Theme.endPreview()
            }

            // The genre folders in the wallpapers folder, plus the genre the
            // theme in use names if it has no folder yet.
            FolderListModel {
                id: folders
                folder: "file://" + Theme.wallpapersDir
                showFiles: false
                showDotAndDotDot: false
            }
            readonly property var genreFolders: {
                const names = []
                for (let i = 0; i < folders.count; i++) names.push(folders.get(i, "fileName"))
                return names
            }
            readonly property var genreOptions: {
                const names = genreFolders.slice()
                if (pickedGenre && !names.includes(pickedGenre)) names.push(pickedGenre)
                return names.map(g => ({ value: g, label: g }))
                    .concat([{ value: "/new", label: "New genre…" }])
            }

            function save() {
                if (problem !== "") return
                Theme.savePalettes(JSON.parse(JSON.stringify(list)))
                Settings.appearance.palette = fullName
                Ui.newPaletteOpen = false
            }
            function discard() {
                Theme.endPreview()
                Ui.newPaletteOpen = false
            }

            SettingsGroup {
                icon: Icons.plus
                title: "New palette"

                SettingRow {
                    label: "Genre"
                    description: "A folder in " + Theme.wallpapersDir.replace(Quickshell.env("HOME"), "~")
                    OptionSelect {
                        options: window.genreOptions
                        value: window.newGenre || window.noGenres ? "/new" : window.genre
                        onPicked: value => {
                            window.newGenre = value === "/new"
                            if (window.newGenre) genreField.focusInput()
                            else window.pickedGenre = value
                        }
                    }
                }
                SettingRow {
                    visible: window.newGenre || window.noGenres
                    label: "New genre"
                    description: "Its folder is made on Save"
                    TextField {
                        id: genreField
                        placeholder: "e.g. Evangelion"
                        invalid: text.trim() !== "" && Theme.genreProblem(text.trim()) !== ""
                        onAccepted: nameField.focusInput()
                    }
                }
                SettingRow {
                    label: "Name"
                    description: window.name.trim() ? `Saved as "${window.fullName}"` : ""
                    TextField {
                        id: nameField
                        placeholder: "e.g. Red"
                        onTextChanged: window.name = text
                        onAccepted: window.save()
                    }
                }
            }

            PaletteColors {
                colors: window.colors
                onColorEdited: (key, hex) => {
                    const c = Object.assign({}, window.colors)
                    c[key] = hex
                    window.colors = c
                }
            }
        }
    }
}
