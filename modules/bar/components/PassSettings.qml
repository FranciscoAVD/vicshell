import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config

// The Passwords widget's own rows in Settings › Widgets (see BarWidgets).
FlexColumn {
    Layout.fillWidth: true
    gap: Look.gap.group

    SettingRow {
        label: "Clear clipboard"
        description: "After copying a password or username"

        OptionSelect {
            options: [{ value: 15, label: "After 15 seconds" }, { value: 45, label: "After 45 seconds" },
                      { value: 90, label: "After 90 seconds" }, { value: 0, label: "Never" }]
            value: Settings.pass.clearSeconds
            onPicked: value => Settings.pass.clearSeconds = value
        }
    }
}
