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
    //   { id, name, image, state, status, ports, links, project, template,
    //     url, urlPort }
    // state is docker's (running, exited, paused, created, restarting,
    // removing, dead), status its description ("Up 2 hours (healthy)"),
    // ports the published host ports, links the web addresses to try. project
    // is its Compose project, if any, and template whether that was made from
    // one of ContainerTemplates; url is how to connect to it, from its
    // vicshell.url label, and urlPort the port in that.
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
        command: ["sh", "-c", "command -v docker > /dev/null || exit 127; exec docker ps --all --format \"$1\"", "sh", format]
        // Labels one by one: docker's own list of them can't be taken apart
        // when a value has a comma.
        readonly property string format: ["{{json .}}", ...["com.docker.compose.project",
            "com.docker.compose.project.config_files", "vicshell.url"].map(l => `{{.Label "${l}"}}`)].join("\t")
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

    // A line each: a JSON object, then the labels asked for, tab-separated.
    function parse(text) {
        return text.split("\n").filter(l => l !== "").map(l => {
            const [json, project, files, url] = l.split("\t")
            const c = JSON.parse(json)
            const urlPort = Number(url.match(/:(\d+)(?:[/?]|$)/)?.[1] ?? 0)
            return {
                id: c.ID,
                // Linked containers have several names, comma-separated.
                name: c.Names.split(",")[0],
                image: c.Image,
                state: c.State,
                status: c.Status,
                ports: hostPorts(c.Ports),
                // A database's port is no use in a browser.
                links: webLinks(c.Ports).filter(link => url === "" || /^https?:/.test(url)
                    || !link.endsWith(":" + urlPort)),
                project,
                template: [ContainerTemplates.includedDir, ContainerTemplates.userDir]
                    .some(dir => files.startsWith(dir + "/")),
                url,
                urlPort,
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
        start(action, id, ["docker", action, id])
    }

    // Delete a container made from a template, with the rest of its project
    // (other containers and its network), and with `data` its volumes too.
    function removeProject(id, data) {
        const project = byId[id]?.project
        if (!project || !byId[id].template) return
        // From /, as compose would use a compose.yaml in the current folder.
        start("rm", id, ["sh", "-c", `cd / && docker compose --progress quiet -p "$1" down || exit
            [ "$2" = data ] || exit 0
            volumes=$(docker volume ls --quiet --filter "label=com.docker.compose.project=$1") || exit
            [ -z "$volumes" ] || docker volume rm $volumes > /dev/null`, "sh", project, data ? "data" : ""])
    }

    function start(action, id, command) {
        if (!byId[id] || busy[id] || !doing[action]) return
        error = ""
        busy = Object.assign({}, busy, { [id]: doing[action] })
        actionProcess.createObject(root, {
            container: id, name: byId[id].name, action: action,
            command: command,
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
                if (code !== 0) root.fail(`Couldn't ${action === "rm" ? "delete" : action} ${name}`,
                    actionErr.text.trim() || `docker ${action} failed`)
                root.refresh()
                process.destroy()
            }
        }
    }

    // Shown in the popup, or as a notification if it has closed by then.
    function fail(summary, text) {
        error = text
        if (!watching) notify(summary, text)
    }

    // Copy how to connect. It has the password in it, so it's marked for the
    // clipboard history to skip, and goes through stdin, not a command line.
    function copyUrl(id) {
        if (!byId[id]?.url || copier.running) return
        copier.url = byId[id].url
        copier.running = true
    }
    Process {
        id: copier
        property string url
        command: ["wl-copy", "--sensitive"]
        stdinEnabled: true
        onStarted: { write(url); url = ""; stdinEnabled = false }
        onExited: code => {
            stdinEnabled = true
            root.notify(code === 0 ? "Copied connection URL" : "Couldn't copy the connection URL", "")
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
