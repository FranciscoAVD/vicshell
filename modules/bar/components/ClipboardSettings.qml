import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config

// The Clipboard widget's own rows in Settings › Widgets (see BarWidgets).
FlexColumn {
    Layout.fillWidth: true
    gap: Look.gap.group

    SettingRow {
        label: "Record history"
        description: "Keep what you copy, with cliphist"

        Toggle {
            checked: Settings.clipboard.record
            onToggled: checked => Settings.clipboard.record = checked
        }
    }
    SettingRow {
        label: "Keep"
        description: "Older entries are dropped"

        OptionSelect {
            options: [100, 250, 500, 1000].map(n => ({ value: n, label: `${n} entries` }))
            value: Settings.clipboard.maxItems
            onPicked: value => Settings.clipboard.maxItems = value
        }
    }
}
