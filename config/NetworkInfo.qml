pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Network state shared by the bar icon and the network popup, from
// NetworkManager through Quickshell.Networking. Adds what that module
// doesn't expose: IP details (nmcli) and throughput (/sys statistics).
Singleton {
    id: root

    readonly property var devices: Networking.devices.values
    readonly property var wiredDevices: devices.filter(d => d.type === DeviceType.Wired)
    readonly property var wifiDevices: devices.filter(d => d.type === DeviceType.Wifi)
    readonly property var wifiDevice: wifiDevices[0] ?? null

    // The device the bar reports on: a connected one, wired first, else the
    // first wired or Wi-Fi device there is.
    readonly property var device:
        wiredDevices.find(d => d.connected)
        ?? wifiDevices.find(d => d.connected)
        ?? wiredDevices[0] ?? wifiDevices[0] ?? null
    readonly property bool isWifi: device !== null && device.type === DeviceType.Wifi
    readonly property bool connected: device !== null && device.connected

    // The connected Wi-Fi network, if the device is Wi-Fi.
    readonly property var wifiNetwork: isWifi
        ? (device.networks.values.find(n => n.connected) ?? null) : null
    // The SSID, or NetworkManager's connection name ("Wired connection 1"),
    // which the module doesn't expose for wired devices (from nmcli).
    readonly property string connectionName:
        isWifi ? (wifiNetwork?.name ?? "") : (connected ? nmConnection : "")

    // Connected, but NetworkManager can't reach the internet (or is behind
    // a captive portal).
    readonly property bool limited: connected && Networking.canCheckConnectivity
        && [NetworkConnectivity.None, NetworkConnectivity.Portal, NetworkConnectivity.Limited]
            .includes(Networking.connectivity)

    // offline | limited | wired | wifi
    readonly property string state:
        !connected ? "offline" : limited ? "limited" : isWifi ? "wifi" : "wired"

    readonly property string icon: {
        if (!device) return Icons.networkOff
        if (!isWifi) return connected ? Icons.ethernet : Icons.networkOff
        if (!Networking.wifiEnabled) return Icons.wifiOff
        if (!wifiNetwork) return Icons.wifiNone
        return wifiIcon(wifiNetwork.signalStrength)
    }

    // signalStrength is 0..1
    function wifiIcon(strength) {
        return [Icons.wifi1, Icons.wifi2, Icons.wifi3, Icons.wifi4][
            Math.min(3, Math.floor(strength * 4))]
    }

    // Details: connection name, IPv4 with prefix, gateway, DNS, global IPv6

    property string nmConnection: ""
    property string ipv4: ""
    property string gateway: ""
    property var dns: []
    property var ipv6: []

    function refreshDetails() {
        if (!device) {
            nmConnection = ""; ipv4 = ""; gateway = ""; dns = []; ipv6 = []
            return
        }
        details.running = true
    }

    onDeviceChanged: refreshDetails()
    onConnectedChanged: refreshDetails()

    Process {
        id: details
        command: ["nmcli", "-t", "-f", "GENERAL.CONNECTION,IP4.ADDRESS,IP4.GATEWAY,IP4.DNS,IP6.ADDRESS",
                  "device", "show", root.device?.name ?? ""]
        stdout: StdioCollector {
            onStreamFinished: {
                // Lines are KEY[n]:value; IPv6 values keep their colons.
                const get = key => this.text.split("\n")
                    .filter(l => l.startsWith(key + "[") || l.startsWith(key + ":"))
                    .map(l => l.slice(l.indexOf(":") + 1))
                    .filter(v => v !== "")
                root.nmConnection = get("GENERAL.CONNECTION")[0] ?? ""
                root.ipv4 = get("IP4.ADDRESS")[0] ?? ""
                root.gateway = get("IP4.GATEWAY")[0] ?? ""
                root.dns = get("IP4.DNS")
                root.ipv6 = get("IP6.ADDRESS").filter(a => !a.startsWith("fe80:"))
            }
        }
    }

    // Throughput, bytes per second, sampled every second while `sampling`
    // (the popup turns it on while it's open) --------------------------

    property bool sampling: false

    property real rxRate: 0
    property real txRate: 0
    property real lastRx: -1
    property real lastTx: -1

    readonly property string statsDir: device ? `/sys/class/net/${device.name}/statistics/` : ""
    onStatsDirChanged: resetRates()
    onSamplingChanged: resetRates()

    function resetRates() {
        lastRx = -1; lastTx = -1
        rxRate = 0; txRate = 0
    }

    Timer {
        running: root.sampling && root.device !== null
        interval: 1000
        repeat: true
        triggeredOnStart: true
        onTriggered: { rxFile.reload(); txFile.reload() }
    }
    FileView {
        id: rxFile
        path: root.statsDir ? root.statsDir + "rx_bytes" : ""
        onLoaded: {
            const v = Number(text())
            if (root.lastRx >= 0) root.rxRate = Math.max(0, v - root.lastRx)
            root.lastRx = v
        }
    }
    FileView {
        id: txFile
        path: root.statsDir ? root.statsDir + "tx_bytes" : ""
        onLoaded: {
            const v = Number(text())
            if (root.lastTx >= 0) root.txRate = Math.max(0, v - root.lastTx)
            root.lastTx = v
        }
    }

    // 1536 -> "1.5 KB/s"
    function formatRate(bytes) {
        const units = ["B/s", "KB/s", "MB/s", "GB/s"]
        let i = 0
        while (bytes >= 1024 && i < units.length - 1) { bytes /= 1024; i++ }
        return `${bytes < 10 && i > 0 ? bytes.toFixed(1) : Math.round(bytes)} ${units[i]}`
    }
}
