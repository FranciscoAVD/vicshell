pragma Singleton

import QtQuick

// Sizes shared by all components. `spacing` is the raw scale; components use
// the named roles below it (padding, gap, ...) so that the same kind of
// element always gets the same space. Change a role here to restyle every
// place that uses it.
//
// Spacing, radii and fixed sizes grow with the text size setting
// (Theme.textScale), rounded to whole pixels; border widths don't, so lines
// stay crisp. Give a fixed size elsewhere as Look.px(n) to scale it too.
QtObject {
    readonly property real scale: Theme.textScale
    function px(n) { return Math.round(n * scale) }

    readonly property int borderRadius: px(8)
    // One border width for every component, chosen in Settings
    // (appearance.border): "base" 2px or "thin" 1px.
    readonly property var borderWidths: ({ base: 2, thin: 1 })
    readonly property int borderWidth: borderWidths[Settings.appearance.border] ?? borderWidths.base

    readonly property var spacing: ({
        none: 0, xs: px(2), sm: px(4), md: px(8), lg: px(12), xl: px(16)
    })

    // Inner padding, by kind of container
    readonly property var padding: ({
        control: spacing.md,  // Select field, list rows (PickerRow)
        list:    spacing.md,  // inset around a list of rows (Select dropdown)
        surface: spacing.xl,  // bar, bar popups, settings window panes
    })

    // Space between siblings
    readonly property var gap: ({
        label: spacing.xs,  // label and its description
        list:  spacing.xs,  // rows / items in a list
        icon:  spacing.md,  // icon and the text next to it
        items: spacing.md,  // related items (FlexRow/FlexColumn/Grid default)
        group: spacing.lg,  // groups in the bar, setting rows, label and control
        section: spacing.xl, // titled settings groups and the separator between them
    })

    // Popup and the item it opens from
    readonly property int popupOffset: spacing.md
    // Smaller corners for controls inside a surface (fields, list rows)
    readonly property int controlRadius: px(4)
}
