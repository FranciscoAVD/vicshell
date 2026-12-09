import QtQuick
import qs.config

// Keyboard focus indicator: a ring in the palette's `ring` colour drawn
// inside the parent's edges (so a clipping list never cuts it off), shown
// while the parent has active focus. Clicking these controls doesn't focus
// them, so that focus always came from the keyboard (Tab / Shift+Tab, or a
// list opened from the keyboard).
//
// Focusable controls set activeFocusOnTab, add a FocusRing, and click on
// Enter / Space (see Button).
Rectangle {
    // Corner radius of the parent's own shape.
    property real cornerRadius: Look.radius.control
    // Draw the ring this far outside the parent instead, for controls
    // filled with a colour the ring would vanish into (`ring` is the
    // palette's primary): switched-on toggles, primary buttons.
    property real offset: 0

    anchors.fill: parent
    anchors.margins: offset > 0 ? -(offset + border.width) : 0
    // Outside, it follows the parent's curve; square corners stay square.
    radius: offset > 0 && cornerRadius > 0 ? cornerRadius + offset + border.width : cornerRadius
    color: "transparent"
    border.width: Math.max(2, Look.borderWidth)
    border.color: Theme.activePalette.ring
    z: 100
    visible: parent.activeFocus
}
