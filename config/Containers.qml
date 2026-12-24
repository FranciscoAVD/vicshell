pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Docker containers, through the docker command: the list, and starting,
// stopping, restarting, pausing and deleting them. Nothing runs until the
// popup is open (`watching`), so docker isn't started just to be listed
// (its socket starts it on demand).
Singleton {
    id: root

    // Set by the popup while it's open: refreshes the list every few seconds.
    property bool watching: false

    // Running first, then A–Z:
    //   { id, name, image, state, status, ports, links }
    // state is docker's (running, exited, paused, created, restarting,
    // removing, dead), status its description ("Up 2 hours (healthy)"),
    // ports the published host ports, links the web addresses to try.
    property var list: []
    readonly property var byId: list.reduce((all, c) => { all[c.id] = c; return all }, {})
    readonly property int running: list.filter(c => c.state === "running").length
    property bool loaded: false

    // Why there's no list: "" | "missing" (no docker command) | "denied"
    // (not allowed to use it) | "stopped" (not running) | "error"
    property string problem: ""
    property string problemText: ""

    // What's being done to each container, by id: { "3f2a…": "Stopping…" }
    property var busy: ({})
    // The last action that failed, in docker's words.
    property string error: ""

    function refresh() { if (!query.running) query.running = true }

    onWatchingChanged: if (watching) error = ""
    Timer {
        running: root.watching
        interval: 3000
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: query
        command: ["sh", "-c", "command -v docker > /dev/null || exit 127; exec docker ps --all --format '{{json .}}'"]
        stdout: StdioCollector { id: queryOut }
        stderr: StdioCollector { id: queryErr }
        onExited: code => {
            const err = queryErr.text.trim()
            root.problem = code === 0 ? ""
                : code === 127 ? "missing"
                : /permission denied/i.test(err) ? "denied"
                : /cannot connect|failed to connect|daemon running/i.test(err) ? "stopped"
                : "error"
            root.problemText = root.problem === "error" ? err : ""
            root.list = code === 0 ? root.parse(queryOut.text) : []
            root.loaded = true
        }
    }

    // One JSON object per line.
    function parse(text) {
        return text.split("\n").filter(l => l !== "").map(l => {
            const c = JSON.parse(l)
            return {
                id: c.ID,
                // Linked containers have several names, comma-separated.
                name: c.Names.split(",")[0],
                image: c.Image,
                state: c.State,
                status: c.Status,
                ports: hostPorts(c.Ports),
                links: webLinks(c.Ports),
            }
        }).sort((a, b) => (b.state === "running") - (a.state === "running")
            || a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))
    }

    // Ports read "0.0.0.0:8080->80/tcp, [::]:8080->80/tcp, 5432/tcp": only
    // the ones with an arrow are published. IPv4 and IPv6 repeat each other.
    function hostPorts(ports) {
        const found = ports.split(", ").map(p => p.match(/:([\d-]+)->/)?.[1]).filter(p => p)
        return Array.from(new Set(found))
    }
    function webLinks(ports) {
        const local = ["0.0.0.0", "127.0.0.1", "::", "[::]", "::1", "[::1]"]
        const found = ports.split(", ").map(p => p.match(/^(.*):(\d+)->\d+\/tcp$/)).filter(m => m)
            .map(([, host, port]) => `${local.includes(host) ? "localhost" : host}:${port}`)
        return Array.from(new Set(found))
    }

    // Actions --------------------------------------------------------------

    readonly property var doing: ({
        start: "Starting…", stop: "Stopping…", restart: "Restarting…",
        pause: "Pausing…", unpause: "Resuming…", rm: "Deleting…",
    })

    // action is a docker command, one of `doing`. Several containers can be
    // busy at once, each with one action at a time.
    function run(action, id) {
        if (!byId[id] || busy[id] || !doing[action]) return
        error = ""
        busy = Object.assign({}, busy, { [id]: doing[action] })
        actionProcess.createObject(root, {
            container: id, name: byId[id].name, action: action,
            command: ["docker", action, id],
        }).running = true
    }

    Component {
        id: actionProcess

        Process {
            id: process
            required property string container
            required property string name
            required property string action
            stderr: StdioCollector { id: actionErr }
            onExited: code => {
                const left = Object.assign({}, root.busy)
                delete left[container]
                root.busy = left
                if (code !== 0) {
                    root.error = actionErr.text.trim() || `docker ${action} failed`
                    // Stopping can outlast the popup.
                    if (!root.watching) root.notify(`Couldn't ${action === "rm" ? "delete" : action} ${name}`, root.error)
                }
                root.refresh()
                process.destroy()
            }
        }
    }

    // Follow the log in a terminal, from the last 200 lines.
    function logs(id) {
        inTerminal('docker logs --follow --tail 200 "$1"; echo; read -rp "Press Enter to close"', id)
    }
    // A shell inside the container: bash if it has it, else sh. 126 and 127
    // mean it has neither.
    function shell(id) {
        inTerminal(`docker exec -it "$1" sh -c 'command -v bash > /dev/null && exec bash; exec sh'
            code=$?; [ $code -eq 126 ] || [ $code -eq 127 ] && { echo; read -rp "Press Enter to close"; }`, id)
    }
    function inTerminal(script, id) {
        if (byId[id]) Quickshell.execDetached(Terminal.wrap(["bash", "-c", script, "bash", id]))
    }

    function openLink(link) { Quickshell.execDetached(["xdg-open", "http://" + link]) }

    // Start docker itself; polkit asks for the password (see PolkitPrompt).
    function startDocker() { if (!starter.running) starter.running = true }
    Process {
        id: starter
        command: ["systemctl", "start", "docker.service"]
        stderr: StdioCollector { id: starterErr }
        onExited: code => {
            root.refresh()
            if (code === 0) root.notify("Docker started", "")
            else root.notify("Couldn't start Docker", starterErr.text.trim().split("\n")[0])
        }
    }

    function notify(summary, body) {
        Quickshell.execDetached(["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify", "--",
            "Containers", "0", "docker", summary, body,
            "[]", '{"transient": <true>}', "4000"])
    }
}
