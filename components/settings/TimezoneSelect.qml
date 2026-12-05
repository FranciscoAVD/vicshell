import QtQuick
import Quickshell.Io
import qs.components
import qs.config

// Select bound to the *system* timezone (timedatectl), not a vicshell setting:
// picking one changes it for every app. Setting it needs polkit
// authentication, so a polkit agent must be running to show the password
// prompt. `error` holds the last failure message, or "" on success.
Select {
    id: root

    property var zones: []
    property string current: ""
    property string error: ""

    // The system may use a legacy alias (e.g. US/Eastern) that isn't in
    // list-timezones; append it so it still shows as selected.
    model: zones.includes(current) || current === "" ? zones : zones.concat([current])
    currentIndex: model.indexOf(current)
    fieldWidth: Look.px(260)

    onActivated: index => {
        const zone = model[index]
        if (zone === current) return
        error = ""
        setZone.command = ["timedatectl", "set-timezone", zone]
        setZone.running = true
    }

    Component.onCompleted: {
        listZones.running = true
        readZone.running = true
    }

    Process {
        id: listZones
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: root.zones = this.text.split("\n").filter(z => z !== "")
        }
    }

    Process {
        id: readZone
        command: ["timedatectl", "show", "--property=Timezone", "--value"]
        stdout: StdioCollector {
            onStreamFinished: root.current = this.text.trim()
        }
    }

    Process {
        id: setZone
        stderr: StdioCollector {
            id: setZoneErr
        }
        // Re-read either way: on failure this puts the Select back on the
        // zone that's actually set.
        onExited: code => {
            if (code !== 0)
                root.error = setZoneErr.text.trim() || "Couldn't change the timezone"
            readZone.running = true
        }
    }
}
