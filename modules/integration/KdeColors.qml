import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keeps KDE/Qt apps (Dolphin, the KDE file dialogs) in the active
// palette's colours: on start and whenever the palette changes (including
// the palette editor's live preview), writes a KDE colour scheme from it
// (scripts/kde-colors.py).
Scope {
    id: root

    // Changes can come in bursts (cycling palettes, editing colours):
    // write once they settle.
    Connections {
        target: Theme
        function onActivePaletteChanged() { settle.restart() }
    }
    Timer {
        id: settle
        interval: 500
        onTriggered: root.apply()
    }
    Component.onCompleted: apply()

    function apply() {
        if (writer.running) { settle.restart(); return }
        writer.command = ["python3", Quickshell.shellPath("scripts/kde-colors.py"),
                          JSON.stringify(Theme.activePalette)]
        writer.running = true
    }

    Process {
        id: writer
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim()) console.warn("KdeColors:", this.text.trim())
        }
    }
}
