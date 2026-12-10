import QtQuick
import QtQuick.Layouts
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
            property string genre: start.genre ?? ""
            property string name: ""
            property var colors: Object.assign({}, Theme.fallbackPalette.colors, start.colors ?? {})
            Component.onCompleted: {
                // Fixed from here on: previewing changes the active palette.
                start = start
                genreField.text = genre
                nameField.focusInput()
            }

            readonly property string fullName: Theme.fullName(genre.trim(), name.trim())
            readonly property string problem:
                Theme.genreProblem(genre.trim())
                || (name.trim() === "" ? "Give it a name" : Theme.paletteNameProblem(fullName))
            readonly property var palette: {
                const p = { name: fullName, colors: colors }
                if (genre.trim()) p.genre = genre.trim()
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
                    TextField {
                        id: genreField
                        placeholder: "None"
                        invalid: Theme.genreProblem(text.trim()) !== ""
                        onTextChanged: window.genre = text
                        onAccepted: nameField.focusInput()
                    }
                }
                SettingRow {
                    label: "Name"
                    description: window.genre.trim() ? `Saved as "${window.fullName}"` : ""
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
