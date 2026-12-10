import QtQuick
import QtQuick.Layouts
import qs.components
import qs.components.settings
import qs.config
import qs.modules.bar

// One group per bar widget (BarWidgets), in the bar's order. The switch in
// each heading turns the widget on or off; "In the drawer" leaves it off
// the bar, to open from the widget launcher; its own settings follow.
FlexColumn {
    gap: Look.gap.section

    SettingsGroup {
        icon: Icons.search
        title: "Widget launcher"

        SettingRow {
            label: "Layout"
            description: "A list with descriptions, or a grid of icons"

            OptionSelect {
                options: [{ value: "list", label: "List" }, { value: "grid", label: "Grid" }]
                value: Settings.launcher.widgets
                onPicked: value => Settings.launcher.widgets = value
            }
        }
    }

    Repeater {
        model: BarWidgets.all.filter(w => !w.fixed)

        FlexColumn {
            id: entry
            required property BarWidget modelData
            required property int index
            Layout.fillWidth: true
            gap: Look.gap.section

            Separator {}

            SettingsGroup {
                icon: entry.modelData.icon
                title: entry.modelData.name
                switchable: true
                checked: BarWidgets.isOn(entry.modelData)
                onToggled: checked => BarWidgets.setOn(entry.modelData.key, checked)

                SettingRow {
                    label: "In the drawer"
                    description: entry.modelData.attentionNote
                        ? "Comes out onto the bar " + entry.modelData.attentionNote
                        : "Off the bar; open it from the widget launcher"

                    Toggle {
                        checked: BarWidgets.inDrawer(entry.modelData)
                        onToggled: checked => BarWidgets.setDrawer(entry.modelData.key, checked)
                    }
                }
                Loader {
                    active: entry.modelData.settings !== null
                    visible: active
                    Layout.fillWidth: true
                    sourceComponent: entry.modelData.settings
                }
            }
        }
    }
}
