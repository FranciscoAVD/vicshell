import QtQuick
import qs.components
import qs.config

// Bar button for the tray popup, in the primary colour while an app in it
// wants attention.
IconButton {
    icon: Icons.tray
    color: Tray.attention ? Theme.activePalette.primary : Theme.activePalette.foreground
}
