pragma Singleton

import QtQuick
import Quickshell

// Transient UI state shared between windows (not saved).
Singleton {
    // The palette editor window (modules/config/PaletteEditor.qml).
    property bool paletteEditorOpen: false
    // The new palette window (modules/config/NewPalette.qml).
    property bool newPaletteOpen: false

    // The widget launcher (modules/launcher/WidgetLauncher.qml).
    property bool widgetLauncherOpen: false

    // Open a bar widget's popup by its key in modules/bar/BarWidgets.qml,
    // from anywhere (the widget launcher). The bar handles it.
    signal openWidget(string key)
}
