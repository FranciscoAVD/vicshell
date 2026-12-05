pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Wallpapers: each palette may set `wallpaper`, a file in this folder.
    // Palettes without one get a plain `background` colour.
    readonly property string wallpaperDir: "file:///home/victoriano/Berserk/"

    // Colors
    //
    // Palettes live in palettes.json next to shell.qml, one entry per
    // palette: { name, wallpaper?, colors: { ... } }. `colors` uses shadcn's
    // theme variables with the same names, as hex values:
    //   background, foreground, card(-foreground), popover(-foreground),
    //   primary(-foreground), secondary(-foreground), muted(-foreground),
    //   accent(-foreground), destructive, border, input, ring, chart-1..5,
    //   sidebar(-foreground), sidebar-primary(-foreground),
    //   sidebar-accent(-foreground), sidebar-border, sidebar-ring
    // Components read them camelCased: "card-foreground" -> cardForeground,
    // "chart-1" -> chart1. Hand edits to the file apply live.
    property var palettes: [resolve(fallbackPalette)]

    FileView {
        id: file
        path: Quickshell.shellPath("palettes.json")
        // Load before anything renders, so the fallback never flashes.
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onLoaded: root.palettes = root.load(text())
        onLoadFailed: error => {
            console.warn("Theme: couldn't read palettes.json, using the built-in palette:", FileViewError.toString(error))
            root.palettes = [root.resolve(root.fallbackPalette)]
        }
    }

    // Parse palettes.json; on any problem keep the built-in palette.
    function load(json) {
        try {
            const list = JSON.parse(json).palettes
            if (!Array.isArray(list) || list.length === 0)
                throw new Error("no palettes in the file")
            return list.map(resolve)
        } catch (e) {
            console.warn("Theme: palettes.json is invalid, using the built-in palette:", e.message)
            return [resolve(fallbackPalette)]
        }
    }

    // One flat object per palette: name, wallpaper and every colour under
    // its camelCased name. Variables a palette leaves out take the fallback
    // palette's value, with a warning naming them.
    function resolve(p) {
        const colors = p.colors || {}
        const missing = Object.keys(fallbackPalette.colors).filter(k => !(k in colors))
        if (missing.length > 0)
            console.warn(`Theme: "${p.name}" doesn't set ${missing.join(", ")}; using the built-in values`)

        const out = { name: p.name, wallpaper: p.wallpaper }
        const merged = Object.assign({}, fallbackPalette.colors, colors)
        for (const key in merged)
            out[key.replace(/-(\w)/g, (_, c) => c.toUpperCase())] = merged[key]
        return out
    }

    // Used when palettes.json is missing or broken, and for variables a
    // palette leaves out: Catppuccin Mocha in shadcn's variables.
    readonly property var fallbackPalette: ({
        name: "Default Theme",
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

    // The active choice is stored by name in Settings; unknown names (e.g. a
    // palette that was renamed) fall back to the first entry.
    readonly property var activePalette:
        palettes.find(p => p.name === Settings.appearance.palette) ?? palettes[0]

    // step: +1 for next, -1 for previous; wraps around both ways.
    function cyclePalette(step = 1) {
        const i = palettes.indexOf(activePalette)
        Settings.appearance.palette = palettes[wrap(i + step, palettes.length)].name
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

    // Text size multipliers for Settings.appearance.textScale: base text
    // at 12, 14 or 16 pt.
    readonly property var textScales: ({ base: 1, md: 14 / 12, lg: 16 / 12 })
    readonly property real textScale: textScales[Settings.appearance.textScale] ?? 1

    // Point sizes by token, scaled by the text size setting.
    readonly property var fontSize: ({
      sm: 10 * textScale, base: 12 * textScale, lg: 14 * textScale,
      // Large readouts, like the alarm and timer times
      xl: 20 * textScale, "2xl": 28 * textScale
    })
}
