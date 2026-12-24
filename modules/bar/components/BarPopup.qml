import QtQuick
import Quickshell
import qs.components
import qs.config

// Base for popups opened from the bar: a themed, bordered Box that opens
// next to anchorItem on the side away from the bar's screen edge, centred
// along the bar or lined up with its start or end (align). Clicking anywhere
// outside the popup closes it. Children go inside the Box.
PopupWindow {
    id: root

    default property alias content: box.content
    required property Item anchorItem
    // The screen edge the bar is on: top, bottom, left or right.
    property string edge: "bottom"
    // Along the bar: center, start (left, or top on a vertical bar) or end.
    property string align: "center"
    // When the popup last closed (ms). See toggle().
    property real closedAt: 0

    // Clicking the bar button while open makes the compositor dismiss the
    // popup on press; the button's click then arrives on release. Ignore a
    // toggle right after a close, or it would immediately reopen.
    //
    // `about` is what to open it for, kept in `subject`, when a widget has
    // several buttons (an app's icon, say): toggling it for another one
    // switches to that instead of closing.
    property var subject: null
    function toggle(about = null) {
        const same = about === subject
        if (visible) {
            visible = false
            if (same) return
        } else if (same && Date.now() - closedAt <= 250) return
        subject = about
        visible = true
    }

    // For popups whose content shrinks while open: the window keeps its tallest
    // height until closed and only the box shrinks, toward the bar, as resizing
    // the window makes it flash. Clicks beside the box still close it.
    property bool steady: false
    property real tallest: 0
    mask: Region { item: box }

    // Compositor-side popup grab: input inside the popup works normally and
    // any click outside it dismisses it.
    grabFocus: true
    onVisibleChanged: {
        tallest = box.implicitHeight
        if (visible) box.forceActiveFocus()
        else closedAt = Date.now()
    }

    color: "transparent"
    implicitWidth: box.implicitWidth
    implicitHeight: steady ? Math.max(tallest, box.implicitHeight) : box.implicitHeight

    anchor.item: anchorItem
    // A full-size rect shifted away from the screen edge by popupOffset.
    anchor.rect.x: edge === "left" ? Look.popupOffset : edge === "right" ? -Look.popupOffset : 0
    anchor.rect.y: edge === "top" ? Look.popupOffset : edge === "bottom" ? -Look.popupOffset : 0
    anchor.rect.width: anchorItem.width
    anchor.rect.height: anchorItem.height
    anchor.edges: placement(edge, align, false)
    anchor.gravity: placement(edge, align, true)

    // The popup anchors to the midpoint of the rect's side facing the screen
    // centre (or that side's start or end corner), and its gravity grows it
    // toward the centre (and along the bar, away from that corner). Computed
    // from `edge` in one go so a change of edge never yields a mix of old and
    // new sides (e.g. Left | Right, which the compositor rejects).
    function placement(edge, align, gravity) {
        const vertical = edge === "left" || edge === "right"
        const toward = ({ bottom: Edges.Top, top: Edges.Bottom, left: Edges.Right, right: Edges.Left })[edge] ?? Edges.Top
        if (align === "center") return toward
        const start = vertical ? Edges.Top : Edges.Left
        const end = vertical ? Edges.Bottom : Edges.Right
        // Gravity points away from the corner.
        return toward | ((align === "start") !== gravity ? start : end)
    }

    // Keyboard: the popup has the keyboard while open. Focus starts on the
    // box (see onVisibleChanged; Tab then goes to the first control, unless
    // the popup focuses one itself) and Esc closes it.
    Box {
        id: box
        width: parent.width
        height: root.steady ? implicitHeight : parent.height
        // At the end of the window that's anchored to the bar.
        y: {
            const spare = parent.height - height
            if (root.edge === "bottom") return spare
            if (root.edge === "top" || root.align === "start") return 0
            return root.align === "end" ? spare : spare / 2
        }
        onImplicitHeightChanged: if (root.visible) root.tallest = Math.max(root.tallest, implicitHeight)
        focus: true
        Keys.onEscapePressed: root.visible = false
        color: Theme.surface(Theme.activePalette.popover)
        border.width: Look.borderWidth
        border.color: Theme.activePalette.border
    }
}
