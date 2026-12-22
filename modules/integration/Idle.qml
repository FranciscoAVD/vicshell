import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Runs hypridle with a config made from Settings.idle, so the Lock settings
// page sets when the screen locks (modules/lock): after some time idle (the
// screens turn off a minute later) and before suspend. hypridle can't change
// its config while running, so a settings change writes the config again
// and restarts it. The config is $XDG_STATE_HOME/vicshell/hypridle.conf;
// hypridle stops with the shell. Start no other hypridle alongside.
Scope {
    id: root

    readonly property string configPath: Settings.dir + "/hypridle.conf"
    // vicshell's own IPC, by its path (it's run with qs -p).
    readonly property string lockCommand:
        `qs ipc -p ${Quickshell.shellPath("shell.qml")} call lock lock`
    readonly property string screensOn: `hyprctl dispatch 'hl.dsp.dpms({action = "on"})'`
    readonly property string screensOff: `hyprctl dispatch 'hl.dsp.dpms({action = "off"})'`

    readonly property string config: {
        const minutes = Math.max(0, Settings.idle.lockMinutes)
        const lines = [
            "# Written by vicshell from its Lock settings (modules/integration/Idle.qml);",
            "# changes here are overwritten.",
            "",
            "general {",
            `    lock_cmd = ${lockCommand}`,
        ]
        if (Settings.idle.lockBeforeSleep)
            lines.push(
                "    # Lock before suspending, holding the suspend until it's up.",
                "    before_sleep_cmd = loginctl lock-session",
                "    inhibit_sleep = 3")
        lines.push(`    after_sleep_cmd = ${screensOn}`, "}")
        if (minutes > 0)
            lines.push("",
                "listener {",
                `    timeout = ${minutes * 60}`,
                "    on-timeout = loginctl lock-session",
                "}",
                "",
                "listener {",
                `    timeout = ${minutes * 60 + 60}`,
                `    on-timeout = ${screensOff}`,
                `    on-resume = ${screensOn}`,
                "}")
        return lines.join("\n") + "\n"
    }

    // Changes come in bursts (picking through options): apply once settled.
    onConfigChanged: settle.restart()
    Timer {
        id: settle
        interval: 500
        onTriggered: root.apply()
    }
    Component.onCompleted: apply()

    // Write the config, then (re)start hypridle: a running one is stopped
    // first and started again once it has exited.
    property bool restarting: false
    function apply() {
        file.setText(config)
        if (hypridle.running) {
            restarting = true
            hypridle.running = false
        } else {
            hypridle.running = true
        }
    }

    FileView {
        id: file
        path: root.configPath
        // Only written, never read: no error while it doesn't exist yet.
        printErrors: false
    }

    Process {
        id: hypridle
        command: ["hypridle", "-q", "-c", root.configPath]
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim()) console.warn("Idle: hypridle:", this.text.trim())
        }
        onExited: code => {
            if (root.restarting) {
                root.restarting = false
                running = true
            } else if (code !== 0) {
                console.warn(`Idle: hypridle exited with ${code}`)
            }
        }
    }
}
