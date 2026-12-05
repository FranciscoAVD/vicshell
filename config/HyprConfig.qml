pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Values read from Hyprland's running config, so vicshell can match it.
// `ready` turns true once the first read has finished (or failed, in which
// case the fallbacks stay); anything sized from these values should wait
// for it, so it never shows at a guessed size first. Re-read whenever
// Hyprland reloads its config.
Singleton {
    id: root

    // general:gaps_out per side: the space between windows and screen edges.
    property var gapsOut: ({ top: fallbackGap, right: fallbackGap, bottom: fallbackGap, left: fallbackGap })
    readonly property int fallbackGap: 20
    property bool ready: false

    function reload() { gapsQuery.running = true }

    Process {
        id: gapsQuery
        running: true
        command: ["hyprctl", "getoption", "general:gaps_out", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    // css is "top right bottom left", e.g. "20 20 20 20".
                    const [top, right, bottom, left] = JSON.parse(text).css.trim().split(/\s+/).map(Number)
                    if ([top, right, bottom, left].some(isNaN)) throw new Error(`unexpected value: ${text}`)
                    root.gapsOut = { top, right, bottom, left }
                } catch (e) {
                    console.warn(`HyprConfig: couldn't read general:gaps_out, using ${root.fallbackGap}px:`, e)
                }
                root.ready = true
            }
        }
        onExited: code => {
            if (code !== 0) {
                console.warn(`HyprConfig: hyprctl exited with ${code}, using ${root.fallbackGap}px gaps`)
                root.ready = true
            }
        }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") root.reload()
        }
    }
}
