import QtQuick
import qs.config

// Nerd Font icon. Pass a name from Icons, e.g. Icon { icon: Icons.font }.
// Takes the same size tokens and colour override as StyledText.
StyledText {
    property string icon

    text: icon
    font.family: Theme.iconFont
}
