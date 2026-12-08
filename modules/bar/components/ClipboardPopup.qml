import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup from the bar's clipboard button: the clipboard history (cliphist),
// newest first, with search. Picking an entry copies it back to the
// clipboard and closes; paste it with Ctrl+V. Each entry can be deleted,
// or the whole history cleared.
//
// Keys: type to search, Up/Down to move, Enter to copy, Esc to close.
BarPopup {
    id: root

    readonly property real listWidth: Look.px(380)

    // qs ipc -c vicshell call clipboard toggle
    IpcHandler {
        target: "clipboard"
        function toggle(): void { root.toggle() }
    }

    onVisibleChanged: {
        if (!visible) return
        search.clear()
        list.currentIndex = 0
        Clipboard.refresh()
        search.focusInput()
    }

    readonly property string query: search.text.trim().toLowerCase()
    readonly property var shown: query === "" ? Clipboard.entries
        : Clipboard.entries.filter(e => !e.image && e.text.toLowerCase().includes(query))

    function pick(entry) {
        if (!entry) return
        Clipboard.copy(entry.id)
        root.visible = false
    }

    FlexColumn {
        gap: Look.gap.group

        // Header: title and clear all, then the search field (as in the
        // notification center)
        FlexRow {
            Layout.preferredWidth: root.listWidth
            gap: Look.gap.group

            StyledText {
                Layout.fillWidth: true
                font.bold: true
                text: "Clipboard"
            }
            MouseArea {
                id: clear
                visible: Clipboard.entries.length > 0
                implicitWidth: clearLabel.implicitWidth
                implicitHeight: clearLabel.implicitHeight
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: Clipboard.wipe()

                StyledText {
                    id: clearLabel
                    size: "sm"
                    font.underline: clear.containsMouse
                    color: Theme.activePalette.mutedForeground
                    text: "Clear all"
                }
            }
        }

        TextField {
            id: search
            Layout.preferredWidth: root.listWidth
            fieldWidth: root.listWidth
            placeholder: "Search"
            onAccepted: root.pick(root.shown[list.currentIndex])

            Keys.onUpPressed: list.currentIndex = Math.max(0, list.currentIndex - 1)
            Keys.onDownPressed: list.currentIndex = Math.min(root.shown.length - 1, list.currentIndex + 1)
            Keys.onEscapePressed: root.visible = false
        }

        Separator {}

        StyledText {
            visible: root.shown.length === 0
            Layout.preferredWidth: root.listWidth
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.activePalette.mutedForeground
            text: !Clipboard.recording ? "History is off. Turn on Record history in Settings › Widgets."
                : !Clipboard.loaded ? "Loading…"
                : Clipboard.entries.length === 0 ? "Nothing copied yet"
                : "No matches"
        }

        ListView {
            id: list
            visible: root.shown.length > 0
            Layout.preferredWidth: root.listWidth
            Layout.preferredHeight: Math.min(contentHeight, Look.px(420))
            clip: true
            spacing: Look.gap.list
            boundsBehavior: Flickable.StopAtBounds
            model: root.shown
            onModelChanged: currentIndex = 0
            highlightMoveDuration: 0

            delegate: PickerRow {
                id: entry
                required property var modelData
                required property int index
                width: ListView.view.width
                active: index === list.currentIndex
                onClicked: root.pick(modelData)
                onContainsMouseChanged: if (containsMouse) list.currentIndex = index

                Component.onCompleted: Clipboard.thumbnail(modelData)

                FlexColumn {
                    Layout.fillWidth: true
                    Layout.margins: Look.padding.control
                    gap: Look.gap.label

                    // Text: up to two lines
                    StyledText {
                        visible: !entry.modelData.image
                        Layout.fillWidth: true
                        maximumLineCount: 2
                        wrapMode: Text.WrapAnywhere
                        elide: Text.ElideRight
                        textFormat: Text.PlainText
                        text: entry.modelData.text
                    }

                    // Image: thumbnail and its details
                    Image {
                        visible: !!entry.modelData.image
                        Layout.preferredHeight: visible ? Look.px(64) : 0
                        Layout.preferredWidth: visible
                            ? Math.min(Look.px(320), Look.px(64) * entry.modelData.image.width / Math.max(1, entry.modelData.image.height)) : 0
                        fillMode: Image.PreserveAspectFit
                        horizontalAlignment: Image.AlignLeft
                        asynchronous: true
                        sourceSize.height: Look.px(128)
                        source: Clipboard.thumbs[entry.modelData.id] ?? ""
                    }
                    StyledText {
                        visible: !!entry.modelData.image
                        size: "sm"
                        color: Theme.activePalette.mutedForeground
                        text: entry.modelData.image
                            ? `${entry.modelData.image.format.toUpperCase()} · ${entry.modelData.image.width}×${entry.modelData.image.height} · ${entry.modelData.image.size}`
                            : ""
                    }
                }

                BoxIconButton {
                    Layout.alignment: Qt.AlignTop
                    Layout.margins: Look.spacing.xs
                    opacity: entry.containsMouse || containsMouse ? 1 : 0
                    icon: Icons.trash
                    size: "sm"
                    color: Theme.activePalette.mutedForeground
                    padding: Look.spacing.xs
                    onClicked: Clipboard.remove(entry.modelData)
                }
            }
        }
    }
}
