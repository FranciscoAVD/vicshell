import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell.Networking
import qs.components
import qs.components.settings
import qs.config

// Popup from the bar's network button: the connection, its addresses and
// throughput, and (when there is a Wi-Fi device) the Wi-Fi networks to join.
BarPopup {
    id: root

    // The secured network asking for a password, if any.
    property var passwordFor: null
    // Last Wi-Fi connection failure, shown under the switch.
    property string error: ""

    readonly property var wifi: NetworkInfo.wifiDevice

    onVisibleChanged: {
        NetworkInfo.sampling = visible
        if (visible) {
            NetworkInfo.refreshDetails()
            error = ""
        } else {
            passwordFor = null
        }
        // Scan for Wi-Fi networks only while the list is on screen.
        if (wifi) wifi.scannerEnabled = visible
    }

    // qs ipc -p /usr/local/share/vicshell call network toggle
    IpcHandler {
        target: "network"
        function toggle(): void { root.toggle() }
    }

    readonly property string stateText: ({
        offline: "Disconnected",
        limited: "No internet",
        wired: "Ethernet",
        wifi: "Wi-Fi",
    })[NetworkInfo.state]

    // 1000 Mb/s -> "1 Gb/s"
    function formatSpeed(mbps) {
        return mbps >= 1000 ? `${mbps / 1000} Gb/s` : `${mbps} Mb/s`
    }

    // Label/value pairs for the details grid; empty values are left out.
    readonly property var details: [
        ["IPv4", NetworkInfo.ipv4],
        ["Gateway", NetworkInfo.gateway],
        ["DNS", NetworkInfo.dns.join("\n")],
        ["IPv6", NetworkInfo.ipv6.join("\n")],
        ["Link speed", !NetworkInfo.isWifi && NetworkInfo.device?.linkSpeed > 0
            ? formatSpeed(NetworkInfo.device.linkSpeed) : ""],
        ["Download", NetworkInfo.connected ? NetworkInfo.formatRate(NetworkInfo.rxRate) : ""],
        ["Upload", NetworkInfo.connected ? NetworkInfo.formatRate(NetworkInfo.txRate) : ""],
    ].filter(([, value]) => value !== "")

    FlexColumn {
        gap: Look.gap.group

        // Header: icon, connection name, device and state
        FlexRow {
            gap: Look.gap.group

            Icon {
                icon: NetworkInfo.icon
                size: "lg"
                color: NetworkInfo.connected ? Theme.activePalette.primary : Theme.activePalette.mutedForeground
            }
            FlexColumn {
                gap: Look.gap.label

                StyledText {
                    text: NetworkInfo.connectionName || (NetworkInfo.device ? "Not connected" : "No network device")
                }
                StyledText {
                    visible: NetworkInfo.device !== null
                    size: "sm"
                    color: NetworkInfo.state === "limited" ? Theme.activePalette.destructive
                                                          : Theme.activePalette.mutedForeground
                    text: `${NetworkInfo.device?.name ?? ""} · ${root.stateText}`
                }
            }
        }

        GridContainer {
            visible: root.details.length > 0
            columns: 2
            rowGap: Look.gap.list
            columnGap: Look.gap.group

            // Flattened [label, value, label, value, ...]: labels muted.
            Repeater {
                model: [].concat(...root.details)

                StyledText {
                    required property string modelData
                    required property int index

                    Layout.alignment: Qt.AlignTop
                    text: modelData
                    color: index % 2 === 0 ? Theme.activePalette.mutedForeground
                                           : Theme.activePalette.foreground
                }
            }
        }

        // Wi-Fi: on/off switch and the networks in range, or a note when
        // there's no Wi-Fi device
        FlexColumn {
            Layout.fillWidth: true
            gap: Look.gap.items

            Separator {}

            FlexRow {
                Layout.fillWidth: true
                gap: Look.gap.group

                StyledText { text: "Wi-Fi"; Layout.fillWidth: true }
                Toggle {
                    visible: root.wifi !== null
                    checked: Networking.wifiEnabled
                    onToggled: checked => Networking.wifiEnabled = checked
                }
            }

            StyledText {
                visible: root.wifi === null
                size: "sm"
                color: Theme.activePalette.mutedForeground
                text: "No Wi-Fi adapter found"
            }

            StyledText {
                visible: root.error !== ""
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                size: "sm"
                color: Theme.activePalette.destructive
                text: root.error
            }

            FlexColumn {
                visible: root.wifi !== null && Networking.wifiEnabled
                Layout.fillWidth: true
                gap: Look.gap.list

                Repeater {
                    // Strongest first. Re-sorts when networks come and go.
                    model: root.wifi
                        ? root.wifi.networks.values.slice().sort((a, b) => b.signalStrength - a.signalStrength)
                        : []

                    FlexColumn {
                        id: entry
                        required property var modelData

                        readonly property bool secured: modelData.security !== WifiSecurityType.Open
                        readonly property bool askingPassword: root.passwordFor === modelData

                        Layout.fillWidth: true
                        gap: Look.gap.list

                        Connections {
                            target: entry.modelData
                            function onConnectionFailed(reason) {
                                root.error = `${entry.modelData.name}: ${ConnectionFailReason.toString(reason)}`
                            }
                        }

                        PickerRow {
                            active: entry.modelData.connected
                            onClicked: {
                                root.error = ""
                                const n = entry.modelData
                                if (n.connected) n.disconnect()
                                else if (n.known || !entry.secured) n.connect()
                                else {
                                    root.passwordFor = entry.askingPassword ? null : n
                                    if (root.passwordFor) password.focusInput()
                                }
                            }

                            Icon { icon: NetworkInfo.wifiIcon(entry.modelData.signalStrength) }
                            StyledText {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                text: entry.modelData.name
                            }
                            StyledText {
                                visible: entry.modelData.stateChanging
                                size: "sm"
                                color: Theme.activePalette.mutedForeground
                                text: entry.modelData.connected ? "Disconnecting…" : "Connecting…"
                            }
                            Icon {
                                visible: entry.secured
                                icon: Icons.lock
                                size: "sm"
                                color: Theme.activePalette.mutedForeground
                            }
                        }

                        TextField {
                            id: password
                            visible: entry.askingPassword
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            placeholder: "Password"
                            onAccepted: {
                                entry.modelData.connectWithPsk(text)
                                clear()
                                root.passwordFor = null
                            }
                        }
                    }
                }
            }
        }
    }
}
