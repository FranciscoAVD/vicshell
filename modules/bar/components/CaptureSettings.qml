import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config

// The Screen capture widget's own rows in Settings › Widgets (see BarWidgets).
FlexColumn {
    Layout.fillWidth: true
    gap: Look.gap.group

    SettingRow {
        label: "Record desktop audio"
        description: "Include what's playing in screen recordings"

        Toggle {
            checked: Settings.capture.recordAudio
            onToggled: checked => Settings.capture.recordAudio = checked
        }
    }
}
