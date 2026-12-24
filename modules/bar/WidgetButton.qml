import QtQuick

// A widget's button on the bar, shown while BarWidgets says so. Handle
// onClicked: open its popup, for `subject` if the button has one (see
// BarPopup.toggle).
Loader {
    id: root

    required property BarWidget modelData
    readonly property var subject: item?.subject ?? null
    signal clicked()

    visible: BarWidgets.onBar(modelData)
    sourceComponent: modelData.button
    onLoaded: item.clicked.connect(() => root.clicked())
}
