import QtQuick
import qs.components
import qs.config

// Bar button for the password store popup: an open lock while gpg-agent
// remembers the passphrase (copies won't ask for it), and in the primary
// colour while a copied password or username is waiting to be cleared.
IconButton {
    icon: Pass.unlocked ? Icons.lockOpen : Icons.key
    color: Pass.onClipboard ? Theme.activePalette.primary : Theme.activePalette.foreground
}
