import QtQuick
import QtQuick.Layouts
import qs.components
import qs.config

// Every colour variable of a palette, in titled groups of ColorFields.
// `colors` is a palette's colours (kebab-case keys, as in palettes.json);
// keys it leaves out show the built-in value the shell would use. Edits
// come out as colorEdited(key, hex): the owner updates `colors`.
FlexColumn {
    id: root

    property var colors: ({})

    signal colorEdited(string key, string hex)

    // The colour variables in groups, as shown.
    readonly property var groups: [
        { title: "Base", keys: ["background", "foreground"] },
        { title: "Surfaces", keys: ["card", "card-foreground", "popover", "popover-foreground"] },
        { title: "Brand", keys: ["primary", "primary-foreground", "secondary", "secondary-foreground",
                                 "accent", "accent-foreground"] },
        { title: "States", keys: ["muted", "muted-foreground", "destructive"] },
        { title: "Lines", keys: ["border", "input", "ring"] },
        { title: "Charts", keys: ["chart-1", "chart-2", "chart-3", "chart-4", "chart-5"] },
        { title: "Sidebar", keys: ["sidebar", "sidebar-foreground", "sidebar-primary",
                                   "sidebar-primary-foreground", "sidebar-accent",
                                   "sidebar-accent-foreground", "sidebar-border", "sidebar-ring"] },
    ]

    function colorOf(key) { return colors?.[key] ?? Theme.fallbackPalette.colors[key] }
    // The colour a text colour sits on: "card-foreground" on "card",
    // "foreground" on "background"; "" for the rest.
    function baseOf(key) {
        return key === "foreground" ? "background"
            : key.endsWith("-foreground") ? key.slice(0, -"-foreground".length) : ""
    }

    Layout.fillWidth: true
    gap: Look.gap.section

    Repeater {
        model: root.groups

        SettingsGroup {
            required property var modelData
            icon: Icons.palette
            title: modelData.title

            Repeater {
                model: modelData.keys

                ColorField {
                    required property string modelData
                    key: modelData
                    value: root.colorOf(modelData)
                    baseValue: root.baseOf(modelData) ? root.colorOf(root.baseOf(modelData)) : ""
                    onEdited: hex => root.colorEdited(modelData, hex)
                }
            }
        }
    }
}
