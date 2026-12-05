import QtQuick
import qs.components
import qs.components.settings
import qs.config

FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.bell
        title: "Notifications"

        SettingRow {
            label: "Position"
            description: "Where new notifications appear"
            NotificationPositionSelect {}
        }
        SettingRow {
            label: "Layout"
            description: "Behaviour between multiple notifications"
            NotificationLayoutSelect {}
        }
        SettingRow {
            label: "Do not disturb"
            description: "Hide non-critical notifications"

            Toggle {
                checked: Settings.notifications.doNotDisturb
                onToggled: checked => Settings.notifications.doNotDisturb = checked
            }
        }
    }
}
