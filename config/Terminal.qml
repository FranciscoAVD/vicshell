pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The default terminal, as xdg-terminal-exec sees it. That's the one place
// it's set: Hyprland's terminal bind, the launcher (for Terminal=true apps)
// and other programs all go through xdg-terminal-exec, which picks the
// first installed terminal listed in ~/.config/xdg-terminals.list.
Singleton {
    id: root

    // Installed terminals, A–Z.
    readonly property var list: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && (e.categories ?? []).includes("TerminalEmulator"))
        .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))

    // Desktop entry ID of the terminal xdg-terminal-exec would run, e.g.
    // "kitty.desktop"; "" until known or if none is found.
    property string current: ""

    readonly property string configPath:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config")
        + "/xdg-terminals.list"

    // "kitty" or "kitty.desktop" -> "kitty.desktop"
    function desktopId(id) { return id.endsWith(".desktop") ? id : id + ".desktop" }

    // Make `id` the default: list it first in xdg-terminals.list, keeping
    // the other lines (fallbacks, comments) below it. A desktop-specific
    // list (e.g. hyprland-xdg-terminals.list) would still win; `current`
    // is read back from xdg-terminal-exec so it shows what really runs.
    function set(id) {
        id = desktopId(id)
        const rest = config.text().split("\n").filter(l => l.trim() !== "" && l.trim() !== id)
        config.setText([id, ...rest].join("\n") + "\n")
    }

    // Wrap a command so it runs in the default terminal.
    function wrap(command) { return ["xdg-terminal-exec", ...command] }

    FileView {
        id: config
        path: root.configPath
        blockLoading: true
        watchChanges: true
        onFileChanged: { reload(); query.running = true }
        onSaved: query.running = true
        // Missing until a terminal is first picked.
        printErrors: false
    }

    Process {
        id: query
        running: true
        command: ["xdg-terminal-exec", "--print-id"]
        // Strip an action suffix ("kitty.desktop:new-window").
        stdout: StdioCollector { onStreamFinished: root.current = this.text.trim().split(":")[0] }
        onExited: code => { if (code !== 0) root.current = "" }
    }
}
