pragma Singleton

import QtQuick

// Sizes shared by all components. `spacing` is the raw scale; components use
// the named roles below it (padding, gap, ...) so that the same kind of
// element always gets the same space. Change a role here to restyle every
// place that uses it.
//
// Spacing has a table per text size (Settings.appearance.textScale); it
// grows less than the text. One-off sizes grow with the text
// (Theme.textScale), rounded to whole pixels: give a fixed size elsewhere as
// Look.px(n) to scale it too. Radii follow Settings.appearance.cornerRadius
// and don't scale with the text, so they stay the size the setting names
// (and match Hyprland's windows). Border widths don't scale, so lines stay
// crisp.
QtObject {
    readonly property real scale: Theme.textScale
    function px(n) { return Math.round(n * scale) }

    // Corner radii (px) by role, from Settings.appearance.cornerRadius:
    //   surface  bar, popups, cards, panes (Box); the same as Hyprland's
    //            window rounding
    //   control  fields, buttons, list rows: half the surface radius, so
    //            controls inset in a surface follow its curve
    //   inline   small marks: colour swatches, focus rings on icons and links
    // Pills and circles (toggles, gauges, badges) stay round at every setting.
    readonly property var radius: {
        const r = Math.max(0, Settings.appearance.cornerRadius)
        return { surface: r, control: Math.round(r / 2), inline: Math.round(r / 4) }
    }
    // One border width for every component, chosen in Settings
    // (appearance.border): "base" 2px or "thin" 1px.
    readonly property var borderWidths: ({ base: 2, thin: 1 })
    readonly property int borderWidth: borderWidths[Settings.appearance.border] ?? borderWidths.base

    readonly property var spacings: ({
        sm:   { none: 0, xs: 2, sm: 3, md: 7,  lg: 10, xl: 14 },
        base: { none: 0, xs: 2, sm: 4, md: 8,  lg: 12, xl: 16 },
        md:   { none: 0, xs: 2, sm: 4, md: 9,  lg: 13, xl: 17 },
        lg:   { none: 0, xs: 2, sm: 4, md: 10, lg: 14, xl: 18 },
    })
    readonly property var spacing: spacings[Settings.appearance.textScale] ?? spacings.base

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
}
