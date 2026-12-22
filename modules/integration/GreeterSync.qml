import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

// Keeps the login screen (modules/greeter) in the shell's look. The greeter
// runs as greetd's user, who can't read this home, so on start and whenever
// the palette, its wallpaper or the appearance and clock settings change,
// this copies them to a folder it can read:
//   palettes.json   the active palette alone (in its genre), its
//                   wallpaper renamed
//   settings.json   Settings.appearance and Settings.clock
//   wallpapers/<genre>/wallpaper.<ext>  the active palette's wallpaper
// The greeter reads them through $VICSHELL_PALETTES, $VICSHELL_STATE_DIR and
// $VICSHELL_WALLPAPERS. Does nothing until scripts/install-greeter has
// made the folder (writable by you).
Scope {
    id: root

    readonly property string dir: Quickshell.env("VICSHELL_GREETER_DIR") || "/var/lib/vicshell-greeter"

    // Everything the greeter shows, as one string: a change to any of it
    // syncs again.
    readonly property string snapshot: JSON.stringify({
        palette: Theme.rawPalettes.find(p => p.name === Theme.activePalette.name) ?? Theme.fallbackPalette,
        wallpaper: Theme.wallpaperUrl(Theme.activePalette),
        appearance: {
            palette: Theme.activePalette.name,
            font: Settings.appearance.font,
            border: Settings.appearance.border,
            textScale: Settings.appearance.textScale,
            cornerRadius: Settings.appearance.cornerRadius,
            background: Settings.appearance.background,
        },
        clock: {
            use24h: Settings.clock.use24h,
            dateFormat: Settings.clock.dateFormat,
            weekStart: Settings.clock.weekStart,
        },
    })

    // Changes come in bursts (cycling palettes): sync once they settle.
    onSnapshotChanged: settle.restart()
    Timer {
        id: settle
        interval: 1000
        onTriggered: root.apply()
    }
    Component.onCompleted: settle.restart()

    function apply() {
        // Not the palette editor's live preview: ending it syncs again.
        if (Theme.previewName !== "") return
        if (writer.running) { settle.restart(); return }
        const s = JSON.parse(snapshot)
        const src = s.wallpaper.replace(/^file:\/\//, "")
        const ext = src.includes(".") ? src.slice(src.lastIndexOf(".") + 1) : "img"
        const palette = Object.assign({}, s.palette)
        if (src) palette.wallpaper = `wallpaper.${ext}`
        else delete palette.wallpaper

        writer.command = ["sh", "-c", root.script, "sh", dir, src, ext,
            JSON.stringify(Theme.toFile([palette]), null, 2),
            JSON.stringify({ appearance: s.appearance, clock: s.clock }, null, 2),
            palette.genre]
        writer.running = true
    }

    // $1 folder, $2 wallpaper (or ""), $3 its extension, $4 palettes.json,
    // $5 settings.json, $6 the palette's genre. The wallpaper is copied only
    // when it's a different file (compared by content) or in another genre;
    // the wallpapers folder only ever holds the one.
    readonly property string script: `
        [ -d "$1" ] && [ -w "$1" ] || exit 0
        umask 022
        printf '%s\\n' "$4" > "$1/palettes.json.new" && mv -f "$1/palettes.json.new" "$1/palettes.json"
        printf '%s\\n' "$5" > "$1/settings.json.new" && mv -f "$1/settings.json.new" "$1/settings.json"
        target="$1/wallpapers/$6/wallpaper.$3"
        if [ -n "$2" ]; then
            cmp -s "$2" "$target" && exit 0
            rm -rf "$1/wallpapers"
            mkdir -p "$1/wallpapers/$6" && cp -f "$2" "$target"
        else
            rm -rf "$1/wallpapers"
        fi
    `

    // qs ipc -p /usr/local/share/vicshell call greeter sync: sync now (install-greeter
    // calls it once it has made the folder).
    IpcHandler {
        target: "greeter"
        function sync(): void { root.apply() }
    }

    Process {
        id: writer
        stderr: StdioCollector {
            onStreamFinished: if (this.text.trim()) console.warn("GreeterSync:", this.text.trim())
        }
    }
}
