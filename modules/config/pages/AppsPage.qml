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
                options: Terminal.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: Terminal.current || undefined
                onPicked: value => Terminal.set(value)
            }
        }
        SettingRow {
            label: "Browser"
            description: "Opens web links and HTML files, and with Super+Shift+B"

            OptionSelect {
                options: Browser.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: Browser.current || undefined
                onPicked: value => Browser.set(value)
            }
        }
        SettingRow {
            label: "File manager"
            description: "Opens folders, and with Super+Shift+E"

            OptionSelect {
                options: DefaultApps.fileManager.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: DefaultApps.fileManager.current || undefined
                onPicked: value => DefaultApps.fileManager.set(value)
            }
        }
        SettingRow {
            label: "Text editor"
            description: "Opens text files"

            OptionSelect {
                options: DefaultApps.textEditor.list.map(e => ({ value: Apps.desktopId(e.id), label: e.name }))
                value: DefaultApps.textEditor.current || undefined
                onPicked: value => DefaultApps.textEditor.set(value)
            }
        }
    }
}
