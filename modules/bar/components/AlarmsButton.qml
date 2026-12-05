import QtQuick
import qs.components
import qs.config

// Bar button for the alarms popup: a clock, in the primary colour while
// any alarm or timer is on, red while one is ringing.
IconButton {
    icon: Icons.clock
    color: Alarms.isRinging ? Theme.activePalette.destructive
         : Alarms.anyEnabled ? Theme.activePalette.primary
         : Theme.activePalette.foreground
}
