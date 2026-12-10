import QtQuick
import QtQuick.Layouts
import qs.config

// A launcher's results, as a list (icon, name and detail per row; the
// default) or a grid (`columns` across: a large icon over the name). The
// launcher's search field drives it: move(step) steps through the results,
// moveRow(step) a row at a time (a whole row of the grid); chosen(entry) on
// a click. The choice is `current`.
//
// `icon` draws a result's icon: a Component whose root has
// `property var entry` and `property bool large` (set for the grid).
Item {
    id: root

    property var model: []
    property string layout: "list"   // list | grid
    property int columns: 4
    property Component icon
    // A result's name and detail line (the list only).
    property var nameOf: entry => entry.name ?? ""
    property var detailOf: entry => ""
    property int currentIndex: 0
    readonly property var current: model[currentIndex] ?? null
    readonly property bool grid: layout === "grid"

    signal chosen(var entry)

    function move(step) {
        currentIndex = Math.max(0, Math.min(model.length - 1, currentIndex + step))
    }
    function moveRow(step) { move(step * (grid ? columns : 1)) }
    onModelChanged: currentIndex = 0

    Layout.fillWidth: true
    implicitHeight: model.length === 0 ? 0 : grid ? gridView.shownHeight : listView.shownHeight

    // A result's icon, `large` in the grid.
    component ResultIcon: Loader {
        required property var entry
        required property bool large
        sourceComponent: root.icon
        onLoaded: {
            item.entry = Qt.binding(() => entry)
            item.large = Qt.binding(() => large)
        }
    }

    ListView {
        id: listView
        visible: !root.grid
        anchors.fill: parent
        // Up to 8 rows, then scroll
        readonly property real rowHeight: Look.px(32) + Look.padding.control * 2
        readonly property real shownHeight: Math.min(contentHeight, 8 * (rowHeight + spacing) - spacing)
        clip: true
        spacing: Look.gap.list
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        currentIndex: root.currentIndex
        model: root.grid ? [] : root.model

        delegate: PickerRow {
            id: row
            required property var modelData
            required property int index
            width: ListView.view.width
            // Arrows drive the results from the search field.
            activeFocusOnTab: false
            active: index === root.currentIndex
            onContainsMouseChanged: if (containsMouse) root.currentIndex = index
            onClicked: root.chosen(modelData)

            ResultIcon {
                Layout.preferredWidth: Look.px(32)
                Layout.preferredHeight: Look.px(32)
                entry: row.modelData
                large: false
            }
            FlexColumn {
                Layout.fillWidth: true
                gap: 0
                StyledText {
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: root.nameOf(row.modelData)
                }
                StyledText {
                    readonly property string detail: root.detailOf(row.modelData)
                    visible: detail !== ""
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    text: detail
                }
            }
        }
    }

    // For the grid's cell height: one line of text.
    StyledText { id: lineProbe; visible: false; size: "sm"; text: "Ag" }

    GridView {
        id: gridView
        visible: root.grid
        anchors.fill: parent
        cellWidth: Math.floor(width / root.columns)
        cellHeight: Look.px(48) + lineProbe.implicitHeight + Look.gap.label + Look.padding.control * 2 + Look.gap.list
        // Up to 4 rows, then scroll
        readonly property real shownHeight: Math.min(Math.ceil(root.model.length / root.columns), 4) * cellHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        highlightMoveDuration: 0
        currentIndex: root.currentIndex
        model: root.grid ? root.model : []

        delegate: Item {
            id: cell
            required property var modelData
            required property int index
            width: GridView.view.cellWidth
            height: GridView.view.cellHeight

            PickerRow {
                anchors.fill: parent
                anchors.rightMargin: Look.gap.list
                anchors.bottomMargin: Look.gap.list
                activeFocusOnTab: false
                active: cell.index === root.currentIndex
                onContainsMouseChanged: if (containsMouse) root.currentIndex = cell.index
                onClicked: root.chosen(cell.modelData)

                FlexColumn {
                    Layout.fillWidth: true
                    gap: Look.gap.label

                    ResultIcon {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: Look.px(48)
                        Layout.preferredHeight: Look.px(48)
                        entry: cell.modelData
                        large: true
                    }
                    StyledText {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        // Small, so most names fit a quarter of the width.
                        size: "sm"
                        text: root.nameOf(cell.modelData)
                    }
                }
            }
        }
    }
}
