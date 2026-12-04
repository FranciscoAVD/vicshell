pragma Singleton

import QtQuick

QtObject {
    // Colors
    readonly property var palettes: [
        { name: "Default Theme", bg:"#1e1e2e", fg: "#cdd6f4", accent: "#89b4fa"}
    ]
    property int paletteIdx: 0
    readonly property var activePalette: palettes[paletteIdx]

    function cyclePalette() {
        paletteIdx = (paletteIdx + 1) % palettes.length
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

    function cycleFont() {
        fontIdx = (fontIdx+ 1) % fonts.length
    }

    readonly property var fontSize: ({
      sm: 10, base: 12, lg: 14  
    })
}
