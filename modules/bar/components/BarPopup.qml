import QtQuick
import Quickshell
import qs.components
import qs.config

// Base for popups opened from the bar: a themed, bordered Box that opens
// next to anchorItem on the side away from the bar's screen edge, centred
// along the bar (or lined up with its end with alignEnd). Clicking anywhere
// outside the popup closes it. Children go inside the Box.
PopupWindow {
    id: root

    default property alias content: box.content
    required property Item anchorItem
    // The screen edge the bar is on: top, bottom, left or right.
    property string edge: "bottom"
    // Line up with the bar's end (right, or bottom on a vertical bar)
    // instead of centring on it.
    property bool alignEnd: false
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
    onVisibleChanged: {
        if (visible) box.forceActiveFocus()
        else closedAt = Date.now()
    }

    color: "transparent"
    implicitWidth: box.implicitWidth
    implicitHeight: box.implicitHeight

    anchor.item: anchorItem
    // A full-size rect shifted away from the screen edge by popupOffset.
    anchor.rect.x: edge === "left" ? Look.popupOffset : edge === "right" ? -Look.popupOffset : 0
    anchor.rect.y: edge === "top" ? Look.popupOffset : edge === "bottom" ? -Look.popupOffset : 0
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height
    anchor.edges: placement(edge, alignEnd, false)
    anchor.gravity: placement(edge, alignEnd, true)

    // The popup anchors to the midpoint of the rect's side facing the screen
    // centre (or that side's end corner with alignEnd), and its gravity grows
    // it toward the centre (and back along the bar with alignEnd). Computed
    // from `edge` in one go so a change of edge never yields a mix of old and
    // new sides (e.g. Left | Right, which the compositor rejects).
    function placement(edge, alignEnd, gravity) {
        const vertical = edge === "left" || edge === "right"
        const toward = ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[edge] ?? Edges.Top
        if (!alignEnd) return toward
        // Along the bar: the end is right (horizontal) or bottom (vertical);
        // gravity points back toward the start.
        const along = gravity ? (vertical ? Edges.Top : Edges.Left)
                              : (vertical ? Edges.Bottom : Edges.Right)
        return toward | along
    }

    // Keyboard: the popup has the keyboard while open. Focus starts on the
    // box (see onVisibleChanged; Tab then goes to the first control, unless
    // the popup focuses one itself) and Esc closes it.
    Box {
        id: box
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: root.visible = false
        color: Theme.surface(Theme.activePalette.popover)
        border.width: Look.borderWidth
        border.color: Theme.activePalette.border
    }
}
