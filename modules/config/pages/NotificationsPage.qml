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
            label: "Duration"
            description: "How long a notification stays"
            NotificationTimeoutSelect {}
        }
        SettingRow {
            label: "Animation"
            description: "Which side notifications slide in from and out to"
            NotificationAnimationSelect {}
        }
        SettingRow {
            label: "Animation speed"
            description: "How fast notifications slide and the stack fans out"
            NotificationSpeedSelect {}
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
