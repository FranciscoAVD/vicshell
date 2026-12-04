pragma Singleton

import QtQuick

QtObject {
    // Wallpapers: each palette may set `wallpaper`, a file in this folder.
    // Palettes without one get a plain `bg` background.
    readonly property string wallpaperDir: "file:///home/victoriano/Berserk/"

    // Colors
    readonly property var palettes: [
        { name: "Default Theme", bg: "#1e1e2e", fg: "#cdd6f4",primary: "#89b4fa", accent: "#89b4fa", accent2: "#89b4fa"},
        { name: "Berserk Neon", bg: "#120326", fg: "#f2f2f2", primary: "#7988D9", accent: "#F2134F", accent2: "#ACF2F2", wallpaper: "berserk-neon.jpg" },
        { name: "Berserk Blue", bg: "#0d0d0d", fg: "#f2f2f2", primary: "#38f2f2", accent: "#1b778c", accent2: "#8dd5f2", wallpaper: "berserk-blue.jpg" },
        { name: "Berserk Green", bg: "#0d0d0d", fg: "#f2f2f2", primary: "#f28c0f", accent: "#97a681", accent2: "#730202", wallpaper: "berserk-green.png" },
        { name: "Berserk Pink", bg: "#0d0d0d", fg: "#f2f2f2", primary: "#f2a7ed", accent: "#f229d1", accent2: "#682d73", wallpaper: "berserk-pink.jpg" },
        { name: "Berserk Red", bg: "#0d0d0d", fg: "#f2f2f2", primary: "#d92b4b", accent: "#8c6056", accent2: "#d92958", wallpaper: "berserk-red.jpg" },
    ]
    property int paletteIdx: 0
    readonly property var activePalette: palettes[paletteIdx]

    // step: +1 for next, -1 for previous; wraps around both ways.
    function cyclePalette(step = 1) {
        paletteIdx = wrap(paletteIdx + step, palettes.length)
    }

    function wrap(i, n) {
        return ((i % n) + n) % n
    }

    // Typography
    readonly property var fonts: [
        "JetBrainsMono Nerd Font",
        "Noto Sans Mono"
    ]
    property int fontIdx: 0
    readonly property var activeFont: fonts[fontIdx]

    // Icons always use the Nerd Font, whatever text font is active
    readonly property string iconFont: "JetBrainsMono Nerd Font"

    function cycleFont(step = 1) {
        fontIdx = wrap(fontIdx + step, fonts.length)
    }

    readonly property var fontSize: ({
      sm: 10, base: 12, lg: 14  
    })
}
