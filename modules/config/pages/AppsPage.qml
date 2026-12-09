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

            OptionSelect {
                options: Terminal.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: Terminal.current || undefined
                onPicked: value => Terminal.set(value)
            }
        }
        SettingRow {
            label: "Browser"

            OptionSelect {
                options: Browser.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: Browser.current || undefined
                onPicked: value => Browser.set(value)
            }
        }
        SettingRow {
            label: "File manager"

            OptionSelect {
                options: DefaultApps.fileManager.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: DefaultApps.fileManager.current || undefined
                onPicked: value => DefaultApps.fileManager.set(value)
            }
        }
        SettingRow {
            label: "Text editor"

            OptionSelect {
                options: DefaultApps.textEditor.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: DefaultApps.textEditor.current || undefined
                onPicked: value => DefaultApps.textEditor.set(value)
            }
        }
    }
}
