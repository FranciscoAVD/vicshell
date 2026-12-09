pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The default web browser, as xdg-settings sees it. That's the one place
// it's set: it handles http(s) links and HTML files in
// ~/.config/mimeapps.list, which xdg-open, GTK, Qt/KDE apps and Hyprland's
// browser bind (through gtk-launch) all read.
Singleton {
    id: root

    // Installed browsers, A–Z.
    readonly property var list: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && (e.categories ?? []).includes("WebBrowser"))
        .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))

    // Desktop entry ID of the default browser, e.g. "firefox.desktop"; ""
    // until known or if none is set.
    property string current: ""

    // Make `id` the default for web links and HTML files.
    function set(id) {
        setter.command = ["xdg-settings", "set", "default-web-browser", Apps.desktopId(id)]
        setter.running = true
    }

    Process {
        id: setter
        // Read back what took, whether or not it worked.
        onExited: code => {
            if (code !== 0) console.warn(`Browser: xdg-settings exited with ${code}`)
            query.running = true
        }
    }

    Process {
        id: query
        running: true
        command: ["xdg-settings", "get", "default-web-browser"]
        stdout: StdioCollector { onStreamFinished: root.current = this.text.trim() }
        onExited: code => { if (code !== 0) root.current = "" }
    }
}
