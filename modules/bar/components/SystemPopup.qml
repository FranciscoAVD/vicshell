import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup from the bar's CPU button: the system (host, OS, kernel, uptime),
// its hardware (maker, board, BIOS, CPU, GPU, memory) and live usage (CPU
// per core, memory, swap, GPU, temperatures, disks).
BarPopup {
    id: root

    readonly property real contentWidth: Look.px(360)

    onVisibleChanged: SystemInfo.active = visible

    // qs ipc -p /usr/local/share/vicshell call system toggle
    IpcHandler {
        target: "system"
        function toggle(): void { root.toggle() }
    }

    // A label/value grid; empty values are left out.
    component Details: GridContainer {
        id: details
        property var rows: []
        Layout.preferredWidth: root.contentWidth
        columns: 2
        rowGap: Look.gap.list
        columnGap: Look.gap.group

        Repeater {
            model: [].concat(...details.rows.filter(([, value]) => value))

            StyledText {
                required property string modelData
                required property int index
                Layout.alignment: Qt.AlignTop
                Layout.fillWidth: index % 2 === 1
                wrapMode: Text.Wrap
                text: modelData
                color: index % 2 === 0 ? Theme.activePalette.mutedForeground : Theme.activePalette.foreground
            }
        }
    }

    component SectionTitle: StyledText {
        size: "sm"
        font.bold: true
        color: Theme.activePalette.mutedForeground
    }

    // Past this the usage bars turn red.
    readonly property real warnAbove: Settings.system.warnAt / 100

    function percent(f) { return `${Math.round(f * 100)}%` }
    function temp(c) {
        if (isNaN(c)) return ""
        return Settings.system.temperatureUnit === "fahrenheit"
            ? `${Math.round(c * 9 / 5 + 32)}°F` : `${Math.round(c)}°C`
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: CPU icon, host, OS
        FlexRow {
            gap: Look.gap.group

            Icon {
                icon: Icons.memory
                size: "lg"
                color: Theme.activePalette.primary
            }
            FlexColumn {
                gap: Look.gap.label
                StyledText { font.bold: true; text: SystemInfo.hostname || "This computer" }
                StyledText {
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: [SystemInfo.vendor, SystemInfo.model].filter(x => x).join(" ")
                }
            }
        }

        SectionTitle { text: "System" }
        Details {
            rows: [
                ["OS", SystemInfo.os],
                ["Kernel", SystemInfo.kernel],
                ["Session", SystemInfo.session],
                ["Uptime", SystemInfo.uptime > 0 ? SystemInfo.formatUptime(SystemInfo.uptime) : ""],
            ]
        }

        Separator {}

        SectionTitle { text: "Hardware" }
        Details {
            rows: [
                ["Maker", SystemInfo.vendor],
                ["Model", SystemInfo.model],
                ["Board", SystemInfo.board],
                ["BIOS", SystemInfo.bios],
                ["CPU", SystemInfo.cpuModel + (SystemInfo.threads ? ` (${SystemInfo.threads} threads)` : "")],
                ["GPU", SystemInfo.gpuName],
                ["Memory", SystemInfo.memTotal > 0 ? SystemInfo.formatBytes(SystemInfo.memTotal) : ""],
            ]
        }

        Separator {}

        SectionTitle { text: "Usage" }

        FlexColumn {
            Layout.preferredWidth: root.contentWidth
            gap: Look.gap.group

            Meter {

                warnAbove: root.warnAbove
                icon: Icons.cpu
                label: "CPU"
                value: [root.percent(SystemInfo.cpu), root.temp(SystemInfo.cpuTemp)].filter(x => x).join(" · ")
                fraction: SystemInfo.cpu
            }

            // One small vertical meter per core
            RowLayout {
                visible: SystemInfo.cores.length > 0
                Layout.fillWidth: true
                Layout.leftMargin: Look.gap.icon + Theme.fontSize.base * 1.6
                spacing: Look.spacing.sm

                Repeater {
                    model: SystemInfo.cores
                    // A thin vertical bar per core, centred in an equal share
                    // of the row.
                    Item {
                        id: core
                        required property real modelData
                        Layout.fillWidth: true
                        implicitHeight: coreGauge.implicitHeight
                        Gauge {
                            id: coreGauge
                            anchors.horizontalCenter: parent.horizontalCenter
                            height: parent.height
                            vertical: true
                            warnAbove: root.warnAbove
                            fraction: core.modelData
                        }
                    }
                }
            }

            Meter {

                warnAbove: root.warnAbove
                icon: Icons.memory
                label: "Memory"
                value: `${SystemInfo.formatBytes(SystemInfo.memUsed)} / ${SystemInfo.formatBytes(SystemInfo.memTotal)}`
                fraction: SystemInfo.memTotal > 0 ? SystemInfo.memUsed / SystemInfo.memTotal : 0
            }

            Meter {

                warnAbove: root.warnAbove
                visible: SystemInfo.swapTotal > 0
                icon: Icons.memory
                label: "Swap"
                value: `${SystemInfo.formatBytes(SystemInfo.swapUsed)} / ${SystemInfo.formatBytes(SystemInfo.swapTotal)}`
                fraction: SystemInfo.swapTotal > 0 ? SystemInfo.swapUsed / SystemInfo.swapTotal : 0
            }

            Meter {

                warnAbove: root.warnAbove
                visible: SystemInfo.hasGpu
                icon: Icons.gpu
                label: "GPU"
                value: [root.percent(SystemInfo.gpuLoad), root.temp(SystemInfo.gpuTemp)].filter(x => x).join(" · ")
                fraction: SystemInfo.gpuLoad
            }

            Meter {

                warnAbove: root.warnAbove
                visible: SystemInfo.hasGpu && SystemInfo.vramTotal > 0
                icon: Icons.gpu
                label: "Video memory"
                value: `${SystemInfo.formatBytes(SystemInfo.vramUsed)} / ${SystemInfo.formatBytes(SystemInfo.vramTotal)}`
                fraction: SystemInfo.vramTotal > 0 ? SystemInfo.vramUsed / SystemInfo.vramTotal : 0
            }

            Repeater {
                model: SystemInfo.disks
                Meter {
                    warnAbove: root.warnAbove
                    required property var modelData
                    icon: Icons.harddisk
                    label: modelData.mount
                    value: `${SystemInfo.formatBytes(modelData.used)} / ${SystemInfo.formatBytes(modelData.size)}`
                    fraction: modelData.size > 0 ? modelData.used / modelData.size : 0
                }
            }
        }
    }
}
