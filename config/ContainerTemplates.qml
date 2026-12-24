pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Templates for new containers: Docker Compose files, the ones that come
// with vicshell (containers/ next to shell.qml) and yours in
// ~/.config/vicshell/containers ($XDG_CONFIG_HOME). One of yours replaces
// the included one with the same file name.
//
// Creating from a template runs `docker compose up` on its file, as a
// project with the chosen name, with $HOST (the address its ports open on),
// $PORT and $PASSWORD set. An x-vicshell block says what to ask for: see
// "Container templates" in the README.
Singleton {
    id: root

    readonly property string includedDir: Quickshell.shellPath("containers")
    readonly property string userDir:
        (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/vicshell/containers"

    // A–Z: { key, path, name, detail, port, password, services, problem }.
    // detail is what it is, in a few words; port is 0 and password "" when
    // it has none; problem is why it can't be used.
    property var list: []
    property bool loaded: false
    // False when docker has no compose command.
    property bool available: true

    // For the form: TCP ports something listens on, and projects whose data
    // is still there after their containers were deleted.
    property var usedPorts: []
    property var dataProjects: []

    // Being created: [{ name, template }]
    property var creating: []

    function refresh() {
        if (!reader.running) reader.running = true
        if (!portQuery.running) portQuery.running = true
        if (!volumeQuery.running) volumeQuery.running = true
    }

    // Compose itself reads the files, filling in the defaults. Records end
    // with \x1e, their fields with \x1f: path, "ok" or "bad", JSON or error.
    Process {
        id: reader
        command: ["sh", "-c", `
            docker compose version > /dev/null 2>&1 || exit 127
            unset HOST PORT PASSWORD
            for file in "$1"/*.yaml "$1"/*.yml "$2"/*.yaml "$2"/*.yml; do
                [ -f "$file" ] || continue
                if out=$(docker compose -p template -f "$file" config --format json 2> /dev/null); then ok=ok
                else ok=bad; out=$(docker compose -p template -f "$file" config 2>&1 > /dev/null); fi
                printf '%s\\037%s\\037%s\\036' "$file" "$ok" "$out"
            done`, "sh", root.includedDir, root.userDir]
        stdout: StdioCollector { id: readerOut }
        onExited: code => {
            root.available = code !== 127
            root.list = root.parse(readerOut.text)
            root.loaded = true
        }
    }

    function parse(text) {
        const found = {}
        for (const record of text.split("\x1e").filter(r => r !== "")) {
            const [path, ok, out] = record.split("\x1f")
            const key = path.slice(path.lastIndexOf("/") + 1).replace(/\.ya?ml$/, "")
            const t = { key, path, name: key, detail: "", port: 0, password: "", services: 1, problem: "" }
            if (ok === "ok") {
                const file = JSON.parse(out)
                const about = file["x-vicshell"] ?? {}
                t.name = String(about.name ?? key)
                t.detail = String(about.detail ?? "")
                t.port = Number(about.port ?? 0) || 0
                t.password = String(about.password ?? "")
                t.services = Object.keys(file.services ?? {}).length
                if (t.services === 0) t.problem = "It has no services"
            } else t.problem = out.trim().split("\n").pop() || "Compose can't read it"
            // Yours come after the included ones.
            found[key] = t
        }
        return Object.values(found)
            .sort((a, b) => a.name.localeCompare(b.name, undefined, { sensitivity: "base" }))
    }

    Process {
        id: portQuery
        command: ["ss", "-Htln"]
        // "LISTEN 0 4096 127.0.0.1:5432 0.0.0.0:*"
        stdout: StdioCollector {
            onStreamFinished: root.usedPorts = this.text.split("\n")
                .map(l => Number(l.trim().split(/\s+/)[3]?.match(/:(\d+)$/)?.[1])).filter(p => p > 0)
        }
    }
    Process {
        id: volumeQuery
        command: ["docker", "volume", "ls", "--filter", "label=com.docker.compose.project",
                  "--format", '{{.Label "com.docker.compose.project"}}']
        stdout: StdioCollector {
            onStreamFinished: root.dataProjects = Array.from(new Set(this.text.split("\n").filter(l => l !== "")))
        }
    }

    // The form's defaults and checks ----------------------------------------

    function taken(name) {
        return creating.some(c => c.name === name)
            || Containers.list.some(c => c.name === name || c.project === name)
    }
    // "postgres", or "postgres-2" and up when that's taken or has old data.
    function freeName(template) {
        const base = template.key.toLowerCase().replace(/[^a-z0-9_-]+/g, "-").replace(/^[^a-z0-9]+/, "") || "container"
        let name = base
        for (let n = 2; taken(name) || dataProjects.includes(name); n++) name = `${base}-${n}`
        return name
    }
    // The template's port or the next one free, also passing over those of
    // containers that are stopped.
    function freePort(template) {
        let port = template.port
        while (port < 65535 && (usedPorts.includes(port) || Containers.list.some(c => c.urlPort === port))) port++
        return port
    }
    // Why each can't be used, or "" if it can.
    function nameProblem(name) {
        if (name === "") return "Give it a name"
        if (name.length < 2) return "Names have at least 2 characters"
        if (!/^[a-z0-9][a-z0-9_-]*$/.test(name)) return "Names take lowercase letters, digits, - and _"
        if (taken(name)) return "There's already a container by that name"
        return ""
    }
    function portProblem(text) {
        const port = Number(text)
        if (!/^\d+$/.test(text) || port < 1 || port > 65535) return "Ports go from 1 to 65535"
        if (usedPorts.includes(port)) return `Port ${port} is in use`
        return ""
    }
    // Letters that need no escaping, as it also goes in the connection URL.
    function passwordProblem(password, template, publish) {
        if (password === "") return "Give it a password"
        if (!/^[A-Za-z0-9._~-]+$/.test(password)) return "Passwords take letters, digits and . _ ~ -"
        if (publish && password === template.password) return "To publish it, use a password other than the default"
        return ""
    }

    // Create ----------------------------------------------------------------

    // The included templates share a network, so a database viewer can reach
    // the databases. Compose doesn't make networks that aren't one project's.
    readonly property string network: "vicshell"

    function create(template, name, port, password, publish) {
        if (nameProblem(name) !== "") return
        Containers.error = ""
        creating = creating.concat([{ name, template: template.name }])
        // In the environment, so the password isn't on a command line.
        const environment = { HOST: publish ? "0.0.0.0" : "127.0.0.1" }
        if (template.port > 0) environment.PORT = String(port)
        if (template.password !== "") environment.PASSWORD = password
        creator.createObject(root, {
            name, environment,
            command: ["sh", "-c", `has() { docker network inspect "$1" > /dev/null 2>&1; }
                # Another creation may make it first: then it's there after all.
                has "$1" || docker network create "$1" > /dev/null || has "$1" || exit
                exec docker compose --progress quiet -p "$2" -f "$3" up --detach`, "sh", root.network, name, template.path],
        }).running = true
    }

    Component {
        id: creator

        Process {
            id: process
            required property string name
            stderr: StdioCollector { id: creatorErr }
            onExited: code => {
                root.creating = root.creating.filter(c => c.name !== name)
                if (code !== 0) Containers.fail(`Couldn't create ${name}`,
                    creatorErr.text.trim().split("\n").pop() || "docker compose failed")
                // Downloading the image can outlast the popup.
                else if (!Containers.watching) Containers.notify(`Created ${name}`, "")
                Containers.refresh()
                root.refresh()
                process.destroy()
            }
        }
    }

    // Your templates folder, in the file manager.
    function openFolder() {
        Quickshell.execDetached(["sh", "-c", 'mkdir -p -- "$1" && exec xdg-open "$1"', "sh", userDir])
    }
}
