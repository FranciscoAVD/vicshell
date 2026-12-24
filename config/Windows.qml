pragma Singleton

import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland

// The open windows, by app, on every workspace.
Singleton {
    id: root

    readonly property var all: ToplevelManager.toplevels.values
    // By app, in the order windows are listed: { id, name, icon, windows }. id is the
    // windows' app ID; icon is "" when none is found.
    readonly property var apps: {
        // Look the names up again once the installed apps are in.
        DesktopEntries.applications.values
        const found = []
        for (const w of all) {
            let app = found.find(a => a.id === w.appId)
            if (!app) {
                const entry = DesktopEntries.heuristicLookup(w.appId)
                found.push(app = { id: w.appId, name: entry?.name || w.appId || w.title,
                    icon: Quickshell.iconPath(entry?.icon || w.appId, true), windows: [] })
            }
            app.windows.push(w)
        }
        return found
    }

    function app(id) { return apps.find(a => a.id === id) ?? null }

    // Hyprland's side of the windows. Kept here so that it's loaded before the
    // first focus(), not by it.
    readonly property var handles: Hyprland.toplevels.values
    function handle(w) { return handles.find(t => t.wayland === w) ?? null }

    // The name of the workspace a window is on: "2", or "magic" for the
    // special workspace special:magic. "" until known.
    function workspace(w) { return handle(w)?.workspace?.name.replace(/^special:/, "") ?? "" }

    // Focus a window, going to its workspace. Through Hyprland, as it leaves
    // a window's own activate() alone unless misc:focus_on_activate is on.
    function focus(w) {
        const address = handle(w)?.address
        if (address) Hyprland.dispatch(`hl.dsp.focus({ window = "address:0x${address.replace(/^0x/, "")}" })`)
        else w.activate()
    }
}
