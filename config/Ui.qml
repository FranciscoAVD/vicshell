pragma Singleton

import QtQuick
import Quickshell

// Transient UI state shared between windows (not saved).
Singleton {
    // The palette editor window (modules/config/PaletteEditor.qml).
    property bool paletteEditorOpen: false
    // The new palette window (modules/config/NewPalette.qml).
    property bool newPaletteOpen: false
}
