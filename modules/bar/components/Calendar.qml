import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import qs.components
import qs.config

// Popup showing months from `cal`, with today highlighted: the current one,
// plus the previous and/or next month when enabled in Settings.calendar.
// Arrows on the outer months step back and forward a month; it reopens on
// the current one.
BarPopup {
    id: root

    // Months away from the current one: -1 is last month, 1 is next month.
    property int monthOffset: 0
    // Bumped on open so every month re-runs cal and today is never stale.
    property int refreshToken: 0

    // Offsets of the months shown, relative to monthOffset.
    readonly property var offsets: (Settings.calendar.showPrevious ? [-1] : [])
        .concat([0])
        .concat(Settings.calendar.showNext ? [1] : [])

    onVisibleChanged: if (visible) {
        monthOffset = 0
        refreshToken++
    }

    // qs ipc -c vicshell call calendar toggle
    IpcHandler {
        target: "calendar"
        function toggle(): void { root.toggle() }
    }

    FlexRow {
        gap: Look.gap.section

        Repeater {
            model: root.offsets

            CalendarMonth {
                required property int modelData
                required property int index

                // Months have 4-6 week rows; top-align so titles line up.
                Layout.alignment: Qt.AlignTop

                month: {
                    const d = new Date()
                    return new Date(d.getFullYear(), d.getMonth() + root.monthOffset + modelData, 1)
                }
                reform: Settings.calendar.reform
                weekStart: Settings.clock.weekStart
                size: Settings.calendar.textSize
                refreshToken: root.refreshToken
                showPrevious: index === 0
                showNext: index === root.offsets.length - 1
                onPrevious: root.monthOffset--
                onNext: root.monthOffset++
            }
        }
    }
}
