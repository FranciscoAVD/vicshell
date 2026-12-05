pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// System, hardware and usage information for the system popup.
// The fixed facts (host, OS, board, CPU, GPU) are read once; usage (CPU,
// memory, swap, temperatures, GPU, disks) is polled every
// Settings.system.refreshSeconds, only while `active` (the popup is open).
Singleton {
    id: root

    property bool active: false

    // System ---------------------------------------------------------------

    readonly property string hostname: hostnameFile.text().trim()
    readonly property string os: (osRelease.text().match(/^PRETTY_NAME="?([^"\n]*)"?/m) ?? [])[1] ?? "Linux"
    readonly property string kernel: kernelFile.text().trim()
    readonly property string session: Quickshell.env("XDG_CURRENT_DESKTOP") ?? ""
    property real uptime: 0  // seconds

    // Hardware -------------------------------------------------------------

    function dmi(name) { return (dmiValues[name] ?? "").trim() }
    property var dmiValues: ({})
    readonly property string vendor: dmi("sys_vendor")
    readonly property string model: dmi("product_name")
    // The board's maker only when it differs from the system's.
    readonly property string board: [dmi("board_vendor") !== vendor ? dmi("board_vendor") : "", dmi("board_name")].filter(x => x).join(" ")
    readonly property string bios: [dmi("bios_vendor"), dmi("bios_version"), dmi("bios_date")].filter(x => x).join(" ")
    readonly property string cpuModel: ((cpuinfo.text().match(/^model name\s*:\s*(.*)$/m) ?? [])[1] ?? "")
        .replace(/\(R\)|\(TM\)/g, "").replace(/\s+CPU\s+@/, " @").replace(/\s+/g, " ").trim()
    readonly property int threads: (cpuinfo.text().match(/^processor\s*:/gm) ?? []).length
    property string gpuName: ""

    // Usage ----------------------------------------------------------------

    property real cpu: 0          // 0..1, all cores
    property var cores: []        // 0..1 per core
    property real memTotal: 0     // bytes
    property real memUsed: 0
    property real swapTotal: 0
    property real swapUsed: 0
    property real cpuTemp: NaN    // °C
    // NVIDIA GPU, via nvidia-smi; hasGpu is false without it.
    property bool hasGpu: false
    property real gpuLoad: 0      // 0..1
    property real vramUsed: 0     // bytes
    property real vramTotal: 0
    property real gpuTemp: NaN
    // Mounted filesystems: [{ mount, size, used }] (bytes)
    property var disks: []

    // Previous /proc/stat counters, per line: [idle, total]
    property var lastStat: ({})

    function refresh() {
        stat.reload(); meminfo.reload(); uptimeFile.reload()
        if (cpuTempFile.path !== "") cpuTempFile.reload()
        if (hasGpu && !gpu.running) gpu.running = true
        if (!df.running) df.running = true
    }

    Timer {
        running: root.active
        repeat: true
        triggeredOnStart: true
        interval: Math.max(1, Settings.system.refreshSeconds) * 1000
        onTriggered: root.refresh()
    }

    // /proc/stat: CPU time per state since boot; usage is the share of
    // non-idle time since the last sample.
    function parseStat(text) {
        const usage = {}, next = {}
        for (const line of text.split("\n")) {
            const m = line.match(/^(cpu\d*)\s+(.*)$/)
            if (!m) continue
            const v = m[2].trim().split(/\s+/).map(Number)
            const idle = v[3] + (v[4] || 0)
            const total = v.slice(0, 8).reduce((a, b) => a + b, 0)
            next[m[1]] = [idle, total]
            const prev = lastStat[m[1]]
            if (prev && total > prev[1])
                usage[m[1]] = 1 - (idle - prev[0]) / (total - prev[1])
        }
        lastStat = next
        if (usage.cpu !== undefined) cpu = usage.cpu
        const c = Object.keys(usage).filter(k => k !== "cpu")
            .sort((a, b) => Number(a.slice(3)) - Number(b.slice(3))).map(k => usage[k])
        if (c.length > 0) cores = c
    }

    function parseMeminfo(text) {
        const kb = name => Number((text.match(new RegExp(`^${name}:\\s+(\\d+)`, "m")) ?? [])[1] ?? 0) * 1024
        memTotal = kb("MemTotal")
        memUsed = memTotal - kb("MemAvailable")
        swapTotal = kb("SwapTotal")
        swapUsed = swapTotal - kb("SwapFree")
    }

    // 1536 -> "1.5 KB"; binary units, as free and df -h show them.
    function formatBytes(bytes) {
        const units = ["B", "KB", "MB", "GB", "TB"]
        let i = 0
        while (bytes >= 1024 && i < units.length - 1) { bytes /= 1024; i++ }
        return `${bytes >= 100 || i === 0 ? Math.round(bytes) : bytes.toFixed(1)} ${units[i]}`
    }

    // 93784 -> "1 day, 2 hr 3 min"
    function formatUptime(seconds) {
        const d = Math.floor(seconds / 86400), h = Math.floor(seconds % 86400 / 3600), m = Math.floor(seconds % 3600 / 60)
        const time = [h ? `${h} hr` : "", `${m} min`].filter(x => x).join(" ")
        return d > 0 ? `${d} day${d > 1 ? "s" : ""}, ${time}` : time
    }

    // Sources ----------------------------------------------------------------

    FileView { id: hostnameFile; path: "/etc/hostname"; blockLoading: true }
    FileView { id: osRelease; path: "/etc/os-release"; blockLoading: true }
    FileView { id: kernelFile; path: "/proc/sys/kernel/osrelease"; blockLoading: true }
    FileView { id: cpuinfo; path: "/proc/cpuinfo"; blockLoading: true }

    FileView { id: stat; path: "/proc/stat"; onLoaded: root.parseStat(text()) }
    FileView { id: meminfo; path: "/proc/meminfo"; onLoaded: root.parseMeminfo(text()) }
    FileView { id: uptimeFile; path: "/proc/uptime"; onLoaded: root.uptime = Number(text().split(" ")[0]) }
    FileView {
        id: cpuTempFile
        path: ""
        printErrors: false
        onLoaded: root.cpuTemp = Number(text()) / 1000
    }

    // The board's DMI strings (readable without root), and the coretemp
    // (or k10temp on AMD) sensor's package temperature.
    Process {
        running: true
        command: ["sh", "-c", `
            cd /sys/class/dmi/id 2>/dev/null && for f in sys_vendor product_name board_vendor board_name bios_vendor bios_version bios_date; do
                printf 'dmi %s=%s\\n' "$f" "$(cat $f 2>/dev/null)"; done
            for h in /sys/class/hwmon/hwmon*; do
                case "$(cat $h/name)" in coretemp|k10temp|zenpower) echo "temp $h/temp1_input"; break;; esac; done`]
        stdout: StdioCollector {
            onStreamFinished: {
                const values = {}
                for (const line of this.text.split("\n")) {
                    let m = line.match(/^dmi (\w+)=(.*)$/)
                    if (m) values[m[1]] = m[2]
                    m = line.match(/^temp (.*)$/)
                    if (m) cpuTempFile.path = m[1]
                }
                root.dmiValues = values
            }
        }
    }

    // The GPU's name: nvidia-smi, or else the first display controller lspci lists.
    Process {
        running: true
        command: ["sh", "-c", `nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -1 | sed 's/^/nvidia /'
            || true; lspci 2>/dev/null | grep -m1 -iE 'vga|3d|display' | sed -E 's/^[^:]*: [^:]*: /lspci /'`]
        stdout: StdioCollector {
            onStreamFinished: {
                const nvidia = (this.text.match(/^nvidia (.+)$/m) ?? [])[1]
                const pci = (this.text.match(/^lspci (.+)$/m) ?? [])[1]
                root.hasGpu = !!nvidia
                root.gpuName = (nvidia ?? pci ?? "").replace(/\s*\(rev \w+\)$/, "")
            }
        }
    }

    Process {
        id: gpu
        command: ["nvidia-smi", "--query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu",
                  "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            // "6, 524, 8192, 40" (%, MiB, MiB, °C)
            onStreamFinished: {
                const v = this.text.split("\n")[0].split(",").map(x => Number(x.trim()))
                if (v.length < 4 || v.some(isNaN)) return
                root.gpuLoad = v[0] / 100
                root.vramUsed = v[1] * 1048576
                root.vramTotal = v[2] * 1048576
                root.gpuTemp = v[3]
            }
        }
    }

    Process {
        id: df
        command: ["df", "-B1", "--output=source,target,size,used",
                  "-x", "tmpfs", "-x", "devtmpfs", "-x", "efivarfs", "-x", "overlay", "-x", "squashfs"]
        stdout: StdioCollector {
            // One entry per device (bind mounts and btrfs subvolumes repeat it),
            // skipping tiny boot partitions.
            onStreamFinished: {
                const seen = new Set(), list = []
                for (const line of this.text.split("\n").slice(1)) {
                    const m = line.trim().match(/^(\S+)\s+(\S+)\s+(\d+)\s+(\d+)$/)
                    if (!m || seen.has(m[1]) || Number(m[3]) < 2 * 1073741824) continue
                    seen.add(m[1])
                    list.push({ mount: m[2], size: Number(m[3]), used: Number(m[4]) })
                }
                root.disks = list
            }
        }
    }
}
