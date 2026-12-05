import QtQuick
import Quickshell.Io
import qs.components
import qs.config

// Select bound to Settings.alarms.sound: the system sounds under
// /usr/share/sounds (by name, like "Alarm clock elapsed"), with a button
// that plays the selected one once.
FlexRow {
    id: root

    // Absolute paths of the sounds found, sorted by name.
    property var sounds: []
    readonly property string current: Settings.alarms.sound
    // The setting's sound, even when it isn't in the list (set by hand).
    readonly property var all: sounds.includes(current) || !current ? sounds : [current].concat(sounds)

    gap: Look.gap.items

    // "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga" -> "Alarm clock elapsed"
    function soundName(path) {
        const base = path.split("/").pop().replace(/\.[^.]+$/, "").replace(/[-_]/g, " ")
        return base.charAt(0).toUpperCase() + base.slice(1)
    }

    Process {
        running: true
        command: ["find", "-L", "/usr/share/sounds", "/usr/local/share/sounds", "-type", "f",
                  "(", "-name", "*.oga", "-o", "-name", "*.ogg", "-o", "-name", "*.wav", ")"]
        stdout: StdioCollector {
            // Leave out the speaker-test sounds.
            onStreamFinished: root.sounds = this.text.split("\n")
                .filter(p => p && !/audio-channel-|audio-test-signal/.test(p))
                .sort((a, b) => root.soundName(a).localeCompare(root.soundName(b)))
        }
    }

    Select {
        model: root.all
        currentIndex: root.all.indexOf(root.current)
        labelOf: path => root.soundName(path)
        onActivated: index => Settings.alarms.sound = root.all[index]
    }

    // Plays the sound once; click again to stop.
    BoxIconButton {
        icon: preview.running ? Icons.pause : Icons.play
        onClicked: preview.running = !preview.running
    }

    Process {
        id: preview
        command: ["ffplay", "-nodisp", "-autoexit", "-loglevel", "quiet", root.current]
    }
}
