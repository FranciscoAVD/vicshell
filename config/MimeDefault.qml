import QtQuick
import Quickshell
import Quickshell.Io

// The default app for one MIME type in ~/.config/mimeapps.list, read and
// set with xdg-mime, and the installed apps that could be it. xdg-open,
// GTK and Qt/KDE apps all read it. Instances live in DefaultApps.
Scope {
    id: root

    required property string mimeType
    // Desktop entry category of the candidates, e.g. "FileManager".
    required property string category

    // Installed candidates, A–Z.
    readonly property var list: DesktopEntries.applications.values
        .filter(e => !e.noDisplay && (e.categories ?? []).includes(root.category))
        .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))

    // Desktop entry ID of the default app, e.g. "org.kde.dolphin.desktop";
    // "" until known or if none is set.
    property string current: ""

    function set(id) {
        setter.command = ["xdg-mime", "default", Apps.desktopId(id), root.mimeType]
        setter.running = true
    }

    Process {
        id: setter
        // Read back what took, whether or not it worked.
        onExited: code => {
            if (code !== 0) console.warn(`MimeDefault: xdg-mime exited with ${code} setting ${root.mimeType}`)
            query.running = true
        }
    }

    Process {
        id: query
        running: true
        command: ["xdg-mime", "query", "default", root.mimeType]
        stdout: StdioCollector { onStreamFinished: root.current = this.text.trim() }
        onExited: code => { if (code !== 0) root.current = "" }
    }
}
