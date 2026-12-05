import QtQuick
import qs.components
import qs.config

// Bar button for the network popup: the connection icon, muted when
// offline or without internet. Rates and details are in the popup.
IconButton {
    icon: NetworkInfo.icon
    color: NetworkInfo.state === "offline" || NetworkInfo.state === "limited"
        ? Theme.activePalette.mutedForeground : Theme.activePalette.foreground
}
