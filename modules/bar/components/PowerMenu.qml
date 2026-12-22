import QtQuick
import Quickshell
import qs.components
import qs.config

// Popup from the bar's power button: lock, log out, restart, shut down.
// An action runs as soon as it's clicked; opening the menu is the
// confirmation step.
BarPopup {
    id: root

    readonly property var actions: [
        // The lock screen (modules/lock), like Super+L.
        { label: "Lock", icon: Icons.lock, lock: true },
        // Same as the SUPER + M bind in ~/.config/hypr/conf/keybinds.lua
        { label: "Log out", icon: Icons.logout,
          command: ["sh", "-c", "command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { label: "Restart", icon: Icons.restart, command: ["systemctl", "reboot"] },
        { label: "Shut down", icon: Icons.power, command: ["systemctl", "poweroff"], destructive: true },
    ]

    FlexColumn {
        gap: Look.gap.list

        Repeater {
            model: root.actions

            delegate: PickerRow {
                id: item
                required property var modelData

                // shadcn menus colour destructive items' text, not their background.
                readonly property color textColor: modelData.destructive
                    ? Theme.activePalette.destructive
                    : Theme.activePalette.popoverForeground

                onClicked: {
                    root.visible = false
                    if (modelData.lock) Ui.locked = true
                    else Quickshell.execDetached(modelData.command)
                }

                Icon { icon: modelData.icon; color: item.textColor }
                StyledText { text: modelData.label; color: item.textColor }
            }
        }
    }
}
