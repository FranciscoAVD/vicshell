import QtQuick
import Quickshell
import qs.components
import qs.config

// Base for popups opened from the bar: a themed, bordered Box that opens
// just above anchorItem (horizontally centred on it). Clicking anywhere
// outside the popup closes it. Children go inside the Box.
PopupWindow {
    id: root

    default property alias content: box.content
    required property Item anchorItem
    // When the popup last closed (ms). See toggle().
    property real closedAt: 0

    // Clicking the bar button while open makes the compositor dismiss the
    // popup on press; the button's click then arrives on release. Ignore a
    // toggle right after a close, or it would immediately reopen.
    function toggle() {
        if (visible) visible = false
        else if (Date.now() - closedAt > 250) visible = true
    }

    // Compositor-side popup grab: input inside the popup works normally and
    // any click outside it dismisses it.
    grabFocus: true
    onVisibleChanged: if (!visible) closedAt = Date.now()

    color: "transparent"
    implicitWidth: box.implicitWidth
    implicitHeight: box.implicitHeight

    anchor.item: anchorItem
    // Full-size rect shifted up by a small gap; Edges.Top anchors to its
    // top-centre point, and Gravity.Top grows the popup upward from there.
    anchor.rect.x: 0
    anchor.rect.y: -Look.popupOffset
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height
    anchor.edges: Edges.Top
    anchor.gravity: Edges.Top

    Box {
        id: box
        anchors.fill: parent
        color: Theme.activePalette.popover
        border.width: Look.borderWidth
        border.color: Theme.activePalette.border
    }
}
