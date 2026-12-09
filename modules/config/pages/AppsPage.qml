import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.terminal
        title: "Default apps"

        SettingRow {
            label: "Terminal"
            description: "Opens with Super+Return and runs terminal apps from the launcher"

            OptionSelect {
                options: Terminal.list.map(e => ({ value: Terminal.desktopId(e.id), label: e.name }))
                value: Terminal.current || undefined
                onPicked: value => Terminal.set(value)
            }
        }
    }
}
