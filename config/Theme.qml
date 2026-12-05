pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Wallpapers: each palette may set `wallpaper`, a file in this folder.
    // Palettes without one get a plain `bg` background.
    readonly property string wallpaperDir: "file:///home/victoriano/Berserk/"

    // Colors
    //
    // Palettes live in palettes.json next to shell.qml. Each one has:
    //   colors: raw colours, Catppuccin-style: a neutral ramp (crust, mantle,
    //           base, surface0-2, overlay0-2, subtext0-1, text) and hues
    //           (red, orange, yellow, green, cyan, blue, purple, pink)
    //   roles:  shadcn-style meanings (background, foreground, card, popover,
    //           primary, secondary, accent, muted, border, input, ring,
    //           destructive, success, warning, and *Fg for text on them).
    //           A role is a colour name, another role, or a literal "#hex".
    // Components should read roles; raw colours are for when a specific hue
    // is wanted. Hand edits to the file apply live.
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

    // One flat object per palette: name, wallpaper, every raw colour and
    // every resolved role. Roles a palette leaves out (e.g. `border`) take
    // the fallback palette's mapping, which only names raw colours that
    // every palette has (border -> surface1, primary -> blue, ...).
    function resolve(p) {
        const out = Object.assign({ name: p.name, wallpaper: p.wallpaper }, p.colors)
        const roles = Object.assign({}, fallbackPalette.roles, p.roles)
        const lookup = (value, depth) => {
            if (value.startsWith("#")) return value
            if (value in p.colors) return p.colors[value]
            if (value in roles && depth < 8) return lookup(roles[value], depth + 1)
            console.warn(`Theme: "${p.name}" refers to unknown colour "${value}"`)
            return "#ff00ff"
        }
        for (const role in roles)
            out[role] = lookup(roles[role], 0)
        // Compat: the names components used before roles existed. Remove
        // once components read background/foreground/secondary directly.
        out.bg = out.background
        out.fg = out.foreground
        out.accent2 = out.secondary
        return out
    }

    // Used when palettes.json is missing or broken: Catppuccin Mocha.
    readonly property var fallbackPalette: ({
        name: "Default Theme",
        colors: {
            crust: "#11111b", mantle: "#181825", base: "#1e1e2e",
            surface0: "#313244", surface1: "#45475a", surface2: "#585b70",
            overlay0: "#6c7086", overlay1: "#7f849c", overlay2: "#9399b2",
            subtext0: "#a6adc8", subtext1: "#bac2de", text: "#cdd6f4",
            red: "#f38ba8", orange: "#fab387", yellow: "#f9e2af", green: "#a6e3a1",
            cyan: "#94e2d5", blue: "#89b4fa", purple: "#cba6f7", pink: "#f5c2e7"
        },
        roles: {
            background: "base", foreground: "text",
            card: "mantle", cardFg: "text", popover: "mantle", popoverFg: "text",
            primary: "blue", primaryFg: "crust",
            secondary: "blue", secondaryFg: "crust",
            accent: "blue", accentFg: "crust",
            muted: "surface0", mutedFg: "subtext0",
            border: "surface1", input: "surface1", ring: "primary",
            destructive: "red", success: "green", warning: "yellow"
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

    readonly property var fontSize: ({
      sm: 10, base: 12, lg: 14
    })
}
