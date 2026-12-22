pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Wallpapers live in ~/Pictures/Wallpapers, one folder per genre
    // (e.g. Berserk). A palette names its `genre` and its `wallpaper`, a
    // file in that genre's folder. Palettes without a wallpaper get a plain
    // `background` colour. $VICSHELL_WALLPAPERS and $VICSHELL_PALETTES
    // replace the folder and palettes.json, as the login screen does to read
    // copies (see GreeterSync).
    readonly property string wallpapersDir:
        Quickshell.env("VICSHELL_WALLPAPERS") || Quickshell.env("HOME") + "/Pictures/Wallpapers"
    function wallpaperUrl(p) {
        if (!p?.wallpaper) return ""
        return "file://" + wallpapersDir + "/" + (p.genre ? p.genre + "/" : "") + p.wallpaper
    }

    // Colors
    //
    // Palettes are yours, like wallpapers: they live in
    // ~/.config/vicshell/palettes.json ($XDG_CONFIG_HOME). Until you save one
    // there (from the palette editor), the defaults that come with vicshell
    // are used: palettes.json next to shell.qml. Once your file exists it's
    // the only one read; delete it to go back to the defaults.
    //
    // Palettes are grouped by genre, in the order they cycle and are listed:
    //   { "genres": [ { "name": "Berserk", "palettes": [
    //       { "name": "Red", "wallpaper"?: "berserk-red.jpg", "colors": { ... } },
    //       ... ] }, ... ] }
    // Every palette is in a genre, and its name is short, unique within the
    // genre: the shell knows it by its full name, genre and name ("Berserk
    // Red", see fullName), which is what Settings stores. A genre is also a
    // folder of wallpapers in wallpapersDir; `wallpaper` is a file there.
    //
    // `colors` uses shadcn's theme variables with the same names, as hex
    // values:
    //   background, foreground, card(-foreground), popover(-foreground),
    //   primary(-foreground), secondary(-foreground), muted(-foreground),
    //   accent(-foreground), destructive, border, input, ring, chart-1..5,
    //   sidebar(-foreground), sidebar-primary(-foreground),
    //   sidebar-accent(-foreground), sidebar-border, sidebar-ring
    // Components read them camelCased: "card-foreground" -> cardForeground,
    // "chart-1" -> chart1. Hand edits to either file apply live.
    //
    // In the shell, palettes are one flat list in file order, each with its
    // `genre` and full `name`:
    property var palettes: [resolve(fallbackPalette)]
    // The same palettes with the file's (kebab-case) colour keys, for the
    // editor: { name (full), genre, wallpaper?, colors }.
    property var rawPalettes: [fallbackPalette]

    readonly property string userPalettesPath: Quickshell.env("VICSHELL_PALETTES") ||
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/vicshell/palettes.json"
    // Whether your palettes file exists (and is read instead of the defaults).
    property bool hasUserPalettes: false

    FileView {
        id: userFile
        path: root.userPalettesPath
        // Load before anything renders, so the fallback never flashes.
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            root.hasUserPalettes = true
            root.palettes = root.load(text())
        }
        onLoadFailed: error => {
            if (error !== FileViewError.FileNotFound)
                console.warn(`Theme: couldn't read ${path}, using the default palettes:`, FileViewError.toString(error))
            root.hasUserPalettes = false
            root.useDefaults()
        }
    }
    FileView {
        id: defaultsFile
        path: Quickshell.shellPath("palettes.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: if (!root.hasUserPalettes) root.useDefaults()
        onLoadFailed: error => {
            console.warn("Theme: couldn't read the default palettes.json:", FileViewError.toString(error))
            if (!root.hasUserPalettes) root.useDefaults()
        }
    }

    // The defaults, or the built-in palette if they can't be read.
    function useDefaults() {
        const text = defaultsFile.loaded ? defaultsFile.text() : ""
        if (text) {
            palettes = load(text)
        } else {
            rawPalettes = [fallbackPalette]
            palettes = [resolve(fallbackPalette)]
        }
    }

    // Parse palettes.json into the flat list; on any problem keep the
    // built-in palette.
    function load(json) {
        try {
            const list = fromFile(JSON.parse(json))
            rawPalettes = list
            return list.map(resolve)
        } catch (e) {
            console.warn("Theme: palettes.json is invalid, using the built-in palette:", e.message)
            rawPalettes = [fallbackPalette]
            return [resolve(fallbackPalette)]
        }
    }

    // The file's genres -> the flat list: { name (full), genre, wallpaper?, colors }.
    function fromFile(data) {
        if (!Array.isArray(data?.genres))
            throw new Error('no "genres" list')
        const list = []
        for (const g of data.genres) {
            if (typeof g?.name !== "string" || g.name.trim() === "")
                throw new Error("a genre without a name")
            for (const p of g.palettes ?? []) {
                if (typeof p?.name !== "string" || p.name.trim() === "")
                    throw new Error(`a palette in "${g.name}" without a name`)
                const out = { name: fullName(g.name, p.name), genre: g.name }
                if (p.wallpaper) out.wallpaper = p.wallpaper
                out.colors = p.colors ?? {}
                list.push(out)
            }
        }
        if (list.length === 0)
            throw new Error("no palettes in the file")
        return list
    }

    // The flat list -> the file's genres, in the order each genre first
    // appears.
    function toFile(list) {
        const genres = []
        for (const p of list) {
            let g = genres.find(g => g.name === p.genre)
            if (!g) genres.push(g = { name: p.genre, palettes: [] })
            const out = { name: shortName(p) }
            if (p.wallpaper) out.wallpaper = p.wallpaper
            out.colors = p.colors ?? {}
            g.palettes.push(out)
        }
        return { genres: genres }
    }

    // One flat object per palette: name, genre, wallpaper and every colour under
    // its camelCased name. Variables a palette leaves out take the fallback
    // palette's value, with a warning naming them.
    function resolve(p) {
        const colors = p.colors || {}
        const missing = Object.keys(fallbackPalette.colors).filter(k => !(k in colors))
        if (missing.length > 0)
            console.warn(`Theme: "${p.name}" doesn't set ${missing.join(", ")}; using the built-in values`)

        const out = { name: p.name, genre: p.genre, wallpaper: p.wallpaper }
        const merged = Object.assign({}, fallbackPalette.colors, colors)
        for (const key in merged)
            out[key.replace(/-(\w)/g, (_, c) => c.toUpperCase())] = merged[key]
        return out
    }

    // Used when palettes.json is missing or broken, and for variables a
    // palette leaves out: Catppuccin Mocha in shadcn's variables.
    readonly property var fallbackPalette: ({
        name: "Default Dark",
        genre: "Default",
        colors: {
            "background": "#1e1e2e", "foreground": "#cdd6f4",
            "card": "#181825", "card-foreground": "#cdd6f4",
            "popover": "#181825", "popover-foreground": "#cdd6f4",
            "primary": "#89b4fa", "primary-foreground": "#11111b",
            "secondary": "#89b4fa", "secondary-foreground": "#11111b",
            "muted": "#313244", "muted-foreground": "#a6adc8",
            "accent": "#89b4fa", "accent-foreground": "#11111b",
            "destructive": "#f38ba8",
            "border": "#45475a", "input": "#45475a", "ring": "#89b4fa",
            "chart-1": "#94e2d5", "chart-2": "#f9e2af", "chart-3": "#cba6f7", "chart-4": "#fab387", "chart-5": "#a6e3a1",
            "sidebar": "#181825", "sidebar-foreground": "#cdd6f4",
            "sidebar-primary": "#89b4fa", "sidebar-primary-foreground": "#11111b",
            "sidebar-accent": "#313244", "sidebar-accent-foreground": "#cdd6f4",
            "sidebar-border": "#45475a", "sidebar-ring": "#89b4fa"
        }
    })

    // Editing (the palette editor) -----------------------------------------
    // The editor works on a draft: preview() shows it across the shell
    // without saving; savePalettes() writes it; endPreview() goes back to
    // what's saved.

    // While previewing, the name of the palette in use within the draft
    // (it may be renamed there); empty otherwise.
    property string previewName: ""

    function preview(list, activeName) {
        palettes = list.map(resolve)
        previewName = activeName
    }

    function endPreview() {
        previewName = ""
        palettes = rawPalettes.map(resolve)
    }

    // The only place palettes reach the disk: creates the folder for each
    // genre in `list` that hasn't one yet in wallpapersDir, then writes your
    // palettes.json (the whole list, so the first save turns the defaults
    // into your own file).
    function savePalettes(list) {
        const genres = list.map(p => p.genre).filter((g, i, all) => g && all.indexOf(g) === i)
        if (genres.length > 0)
            Quickshell.execDetached(["mkdir", "-p", "--", ...genres.map(g => wallpapersDir + "/" + g)])
        // Apply now rather than on the reload, so a renamed palette in use
        // is never briefly missing.
        rawPalettes = list
        palettes = list.map(resolve)
        hasUserPalettes = true
        userFile.setText(JSON.stringify(toFile(list), null, 2) + "\n")
    }

    // The active choice is stored by name in Settings; unknown names (e.g. a
    // palette that was renamed) fall back to the first entry.
    readonly property var activePalette:
        palettes.find(p => p.name === (previewName || Settings.appearance.palette)) ?? palettes[0]

    // Genres in palettes.json order.
    readonly property var genres: palettes.map(p => p.genre ?? "").filter((g, i, all) => all.indexOf(g) === i)
    function palettesIn(genre) { return palettes.filter(p => (p.genre ?? "") === genre) }
    // "#rrggbb" or "#rrggbbaa"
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

    // A palette's full name from its genre and short name: "Berserk" and
    // "Red" make "Berserk Red". The file stores the short name.
    function fullName(genre, name) { return genre ? `${genre} ${name}` : name }

    // Why a genre or a palette's full name can't be used, or "" if it can.
    // A genre becomes a folder in wallpapersDir; "" is no genre.
    function genreProblem(genre) {
        if (genre.includes("/")) return "No slashes in a genre"
        if (genre.startsWith(".")) return "A genre can't start with a dot"
        return ""
    }
    function paletteNameProblem(name, palettes = rawPalettes) {
        if (name.trim() === "") return "Give it a name"
        if (palettes.some(p => p.name === name)) return "There's already a palette by that name"
        return ""
    }

    // A palette's short name, within its genre: "Berserk Red" in Berserk is
    // "Red". The inverse of fullName.
    function shortName(p) {
        return p.genre && p.name.startsWith(p.genre + " ") ? p.name.slice(p.genre.length + 1) : p.name
    }

    // Next palette in the active one's genre. step: +1 for next, -1 for
    // previous; wraps around both ways.
    function cyclePalette(step = 1) {
        const list = palettesIn(activePalette.genre ?? "")
        const i = list.indexOf(activePalette)
        Settings.appearance.palette = list[wrap(i + step, list.length)].name
    }

    // First palette of the next genre (in Theme.genres order). step: +1
    // for next, -1 for previous; wraps around both ways.
    function cycleGenre(step = 1) {
        const i = genres.indexOf(activePalette.genre ?? "")
        Settings.appearance.palette = palettesIn(genres[wrap(i + step, genres.length)])[0].name
    }

    function wrap(i, n) {
        return ((i % n) + n) % n
    }

    // Typography
    readonly property var fonts: [
        "JetBrainsMono Nerd Font",
        "Noto Sans Mono"
    ]
    readonly property string activeFont:
        fonts.includes(Settings.appearance.font) ? Settings.appearance.font : fonts[0]

    // Icons always use the Nerd Font, whatever text font is active
    readonly property string iconFont: "JetBrainsMono Nerd Font"

    function cycleFont(step = 1) {
        const i = fonts.indexOf(activeFont)
        Settings.appearance.font = fonts[wrap(i + step, fonts.length)]
    }

    // Point sizes by token for each text size (Settings.appearance.textScale).
    // Set by hand rather than multiplied, so every size is a whole point and
    // large readouts grow less than body text.
    //   sm   secondary text      base  body text      lg  headings, emphasis
    //   xl, 2xl  large readouts, like the alarm and timer times
    readonly property var typeScales: ({
      sm:   { sm: 9,  base: 10, lg: 12, xl: 18, "2xl": 26 },
      base: { sm: 10, base: 12, lg: 14, xl: 20, "2xl": 28 },
      md:   { sm: 12, base: 14, lg: 16, xl: 22, "2xl": 30 },
      lg:   { sm: 13, base: 16, lg: 18, xl: 24, "2xl": 32 },
    })
    readonly property var fontSize: typeScales[Settings.appearance.textScale] ?? typeScales.base

    // How much bigger body text is than at the base size (1, 7/6 or 4/3):
    // Look.px scales one-off sizes (popup widths, fields, the bar) by it.
    readonly property real textScale: fontSize.base / typeScales.base.base

    // Background opacity for each Settings.appearance.background choice.
    readonly property var backgroundOpacities: ({ solid: 1, subtle: 0.92, translucent: 0.8, glass: 0.65 })

    // A background colour at the opacity chosen in Settings.appearance.background.
    // Use for surfaces (bar, popups, cards, the settings window), never for
    // text, icons or borders, which stay fully opaque.
    readonly property real surfaceOpacity: backgroundOpacities[Settings.appearance.background] ?? 1
    function surface(c) {
        // Palette colours are strings ("#1e1e2e"); Qt.darker(c, 1) turns
        // one into a color without changing it.
        const k = Qt.darker(c, 1)
        return Qt.rgba(k.r, k.g, k.b, k.a * surfaceOpacity)
    }
}
