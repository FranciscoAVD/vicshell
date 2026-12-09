pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Screenshots (grim) and screen recordings (gpu-screen-recorder). The picker
// (modules/capture/CaptureOverlay.qml) calls screenshot() / startRecording()
// with a rect in global layout coordinates: { x, y, width, height }, or a
// screen name to capture a whole monitor.
//
// Screenshots are saved to ~/Pictures/Screenshots, copied to the clipboard
// and announced with a preview; recordings go to ~/Videos/Recordings.
Singleton {
    id: root

    readonly property string pictures: Quickshell.env("HOME") + "/Pictures/Screenshots"
    readonly property string videos: Quickshell.env("HOME") + "/Videos/Recordings"

    // Set by the picker: whether it's open, and what it's for.
    property bool picking: false
    property string pickMode: "screenshot"   // screenshot | record

    readonly property bool recording: recorder.running
    property real recordingSince: 0
    property string recordingFile: ""

    // Open the picker. While recording, record mode stops it instead.
    function pick(mode) {
        if (mode === "record" && recording) { stopRecording(); return }
        pickMode = mode
        picking = true
    }

    function stamp() {
        return Qt.formatDateTime(new Date(), "yyyy-MM-dd_HH-mm-ss")
    }

    // "x,y wxh" for grim; WxH+X+Y for gpu-screen-recorder.
    function grimGeometry(r) { return `${Math.round(r.x)},${Math.round(r.y)} ${Math.round(r.width)}x${Math.round(r.height)}` }
    function gsrRegion(r) { return `${Math.round(r.width)}x${Math.round(r.height)}+${Math.round(r.x)}+${Math.round(r.y)}` }

    // Screenshots ----------------------------------------------------------

    // target: a rect, a screen name, or null for every screen. Waits a
    // moment first so the picker is off screen.
    function screenshot(target) {
        shot.target = target
        shotDelay.restart()
    }

    Timer {
        id: shotDelay
        interval: 150
        onTriggered: {
            const file = `${root.pictures}/Screenshot_${root.stamp()}.png`
            const t = shot.target
            // "-g x,y wxh" for a region, "-o NAME" for a monitor, nothing for all
            const where = !t ? [] : typeof t === "string" ? ["-o", t] : ["-g", root.grimGeometry(t)]
            shot.file = file
            shot.command = ["sh", "-c",
                'dir=$1; file=$2; shift 2; mkdir -p "$dir" && grim "$@" "$file" && wl-copy --type image/png < "$file"',
                "sh", root.pictures, file, ...where]
            shot.running = true
        }
    }

    Process {
        id: shot
        property var target
        property string file
        stderr: StdioCollector { id: shotErr }
        onExited: code => {
            if (code === 0)
                root.announce("Screenshot saved", "Copied to the clipboard", file, true)
            else
                root.failed("Screenshot failed", code, shotErr.text)
        }
    }

    // Recording ------------------------------------------------------------

    // target: a rect or a screen name.
    function startRecording(target) {
        if (recording || !target) return
        const file = `${videos}/Recording_${stamp()}.mp4`
        const where = typeof target === "string" ? ["-w", target] : ["-w", "region", "-region", gsrRegion(target)]
        const audio = Settings.capture.recordAudio ? ["-a", "default_output"] : []
        recordingFile = file
        recorder.command = ["sh", "-c", 'dir=$1; shift; mkdir -p "$dir" && exec gpu-screen-recorder "$@"',
                            "sh", videos, ...where, "-f", "60", ...audio, "-o", file]
        recordingSince = Date.now()
        recorder.running = true
    }

    // gpu-screen-recorder finishes the file on SIGINT.
    function stopRecording() {
        if (recording) recorder.signal(2)
    }

    Process {
        id: recorder
        stderr: StdioCollector { id: recErr }
        onExited: code => {
            // 0, or killed by the SIGINT that stops it
            if (code === 0 || code === 130 || code === 2)
                root.announce("Recording saved", root.durationText(Date.now() - root.recordingSince), root.recordingFile, false)
            else
                root.failed("Recording failed", code, recErr.text)
        }
    }

    // "1:05"
    function durationText(ms) {
        const s = Math.floor(ms / 1000)
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`
    }

    // Notifications --------------------------------------------------------

    function announce(summary, body, file, isImage) {
        NotificationStore.post({
            summary,
            body: `${body}\n${file.replace(Quickshell.env("HOME"), "~")}`,
            icon: isImage ? "camera-photo" : "camera-video",
            image: isImage ? file : "",
            actions: [["open", "Open"], ["folder", "Show in folder"]],
        }, key => {
            if (key === "open") Quickshell.execDetached(["xdg-open", file])
            else if (key === "folder") Quickshell.execDetached(["xdg-open", file.slice(0, file.lastIndexOf("/"))])
        })
    }

    function failed(summary, code, stderr) {
        const missing = code === 127
        NotificationStore.post({
            summary,
            body: missing ? "grim or gpu-screen-recorder isn't installed"
                          : (stderr.trim().split("\n").pop() || `exit code ${code}`),
            icon: "dialog-error",
        })
    }
}
