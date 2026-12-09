pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The default file manager: the app that opens folders (inode/directory)
// in ~/.config/mimeapps.list. That's the one place it's set; xdg-open,
// GTK and Qt/KDE apps and Hyprland's file manager bind (through
// gtk-launch) all read it.
Singleton {
    id: root

    // Installed file managers, A–Z.
    readonly property var list: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && (e.categories ?? []).includes("FileManager"))
        .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))

    // Desktop entry ID of the app that opens folders, e.g.
    // "org.kde.dolphin.desktop"; "" until known or if none is set.
    property string current: ""

    // Make `id` open folders.
    function set(id) {
        setter.command = ["xdg-mime", "default", Apps.desktopId(id), "inode/directory"]
        setter.running = true
    }

    Process {
        id: setter
        // Read back what took, whether or not it worked.
        onExited: code => {
            if (code !== 0) console.warn(`FileManager: xdg-mime exited with ${code}`)
            query.running = true
        }
    }

    Process {
        id: query
        running: true
        command: ["xdg-mime", "query", "default", "inode/directory"]
        stdout: StdioCollector { onStreamFinished: root.current = this.text.trim() }
        onExited: code => { if (code !== 0) root.current = "" }
    }
}
