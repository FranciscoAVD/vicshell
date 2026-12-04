pragma Singleton

import QtQuick

QtObject {
    property int borderRadius: 8
    property int borderWidth: 2

    readonly property var spacing: ({
        none: 0, xs: 2, sm: 4, md: 8, lg: 12, xl: 16
    })

    // Gap between an icon and the text next to it
    readonly property int iconSpacing: spacing.md
}
