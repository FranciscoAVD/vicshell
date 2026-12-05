import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.components
import qs.config

// New notifications as cards in the corner (or edge centre) set in
// Settings.notifications.position, newest nearest the screen edge. Each
// leaves after its timeout (the app's, else Settings.notifications.timeout;
// paused while hovered; critical ones stay) but stays in the notification center until dismissed.
//
// Settings.notifications.animation: the side cards slide in from and
// back out to ("auto": the nearest screen edge; "none": no slide).
//
// Settings.notifications.layout: "spread" lists the cards one after
// another; "stack" piles them with the newest on top and the older ones
// peeking out behind, and fans them out like spread while hovered.
PanelWindow {
    id: root

    // At most this many on screen; older ones wait in the center.
    readonly property int maxToasts: 5
    // How far each older card peeks out from behind the one in front.
    readonly property int peek: Look.spacing.md
    // Older cards beyond this depth are hidden behind the pile.
    readonly property int stackDepth: 3

    readonly property var positions: ["top-left", "top-center", "top-right",
                                      "bottom-left", "bottom-center", "bottom-right"]
    readonly property string position: positions.includes(Settings.notifications.position)
        ? Settings.notifications.position : "top-right"
    readonly property bool atTop: position.startsWith("top")

    // Piled up right now: stack layout and not hovered. Set by
    // updateStacked() rather than bound, so slideMoves is on before the
    // cards move and the fan-out slides.
    property bool stacked: false
    Component.onCompleted: stacked = wantsStack()
    function wantsStack() {
        return Settings.notifications.layout === "stack" && !hover.hovered
    }
    function updateStacked() {
        if (stacked === wantsStack()) return
        slideMoves = true
        endMoves.restart()
        stacked = wantsStack()
    }
    Connections {
        target: Settings.notifications
        function onLayoutChanged() { root.updateStacked() }
    }

    // Animation length multiplier, from Settings.notifications.animationSpeed.
    readonly property real durationScale:
        ({ slow: 2, normal: 1, fast: 0.5 })[Settings.notifications.animationSpeed] ?? 1

    // The side cards slide in from: left | right | top | bottom | none.
    readonly property string slideFrom: {
        const a = Settings.notifications.animation
        if (["left", "right", "top", "bottom", "none"].includes(a)) return a
        if (position.endsWith("left")) return "left"
        if (position.endsWith("right")) return "right"
        return atTop ? "top" : "bottom"
    }

    // Newest first: index is the distance from the screen edge.
    readonly property var shown: NotificationStore.toasts.slice(-maxToasts).reverse()

    // Natural card heights, by index (re-read when cards come, go or resize).
    readonly property var heights: {
        const hs = []
        for (let i = 0; i < cards.count; i++)
            hs.push(cards.itemAt(i)?.implicitHeight ?? 0)
        return hs
    }
    readonly property real frontHeight: heights[0] ?? 0
    readonly property real spreadHeight:
        heights.reduce((sum, h) => sum + h, 0) + Look.gap.items * Math.max(0, heights.length - 1)
    readonly property real stackHeight:
        frontHeight + peek * Math.min(Math.max(0, heights.length - 1), stackDepth)

    // Distance of card i from the screen edge in the current layout.
    // Cards slide to their new place only right after a card leaves (by
    // timeout or click) or the stack fans out or collapses. Arrivals move
    // them at once: animating those made cards bounce.
    property bool slideMoves: false

    // A card has slid out: let the others slide into its space, then
    // remove it.
    function cardLeft(done) {
        slideMoves = true
        endMoves.restart()
        done()
    }

    Timer {
        id: endMoves
        interval: 200 * root.durationScale
        onTriggered: root.slideMoves = false
    }

    function offset(i) {
        if (stacked) return peek * Math.min(i, stackDepth)
        let y = 0
        for (let j = 0; j < i; j++) y += heights[j] + Look.gap.items
        return y
    }

    // The window never changes: it's always mapped and spans the screen's
    // height (beside the bar), and the cards move inside it. Mapping,
    // unmapping or resizing it would set off Hyprland's layer animations,
    // which smear the last frame, or make cards snap without them.
    // Anchored to one horizontal edge only, the layer shell centres it.
    anchors {
        top: true
        bottom: true
        left: position.endsWith("left")
        right: position.endsWith("right")
    }
    // Zone 0: placed beside the bar's reserved space, not under it, and
    // reserves nothing itself.
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "vicshell-notifications"
    margins {
        top: HyprConfig.gapsOut.top
        bottom: HyprConfig.gapsOut.bottom
        left: HyprConfig.gapsOut.left
        right: HyprConfig.gapsOut.right
    }
    color: "transparent"
    // Only the cards take input; clicks anywhere else in the (otherwise
    // transparent) window go through to what's under it.
    implicitWidth: Look.px(360)
    mask: Region { item: visibleArea }

    // The part of the window the cards cover in the current layout
    // (nothing when there are no toasts).
    Item {
        id: visibleArea
        width: parent.width
        height: root.shown.length === 0 ? 0 : root.stacked ? root.stackHeight : root.spreadHeight
        y: root.atTop ? 0 : parent.height - height
    }

    Item {
        anchors.fill: parent

        HoverHandler {
            id: hover
            onHoveredChanged: root.updateStacked()
        }

        Repeater {
            id: cards
            // ScriptModel keeps the cards already on screen when the list
            // changes; a plain array would rebuild them all, replaying their
            // slide-in and restarting their timeouts.
            model: ScriptModel { values: root.shown }

            NotificationCard {
                id: card
                required property var modelData
                required property int index

                readonly property bool behind: root.stacked && index > 0

                notification: modelData
                compact: true
                cardWidth: Look.px(360)
                z: root.shown.length - index

                // In the pile, older cards take the front card's height
                // and only their far edge shows past it.
                height: behind ? root.frontHeight : implicitHeight
                // Also while resizing, so text never spills past the card.
                clip: behind || resize.running
                y: root.atTop ? root.offset(index) : root.height - height - root.offset(index)
                // Shrink toward the edge that peeks out.
                scale: behind ? 1 - 0.04 * Math.min(index, root.stackDepth) : 1
                transformOrigin: root.atTop ? Item.Bottom : Item.Top
                opacity: (behind && index > root.stackDepth ? 0 : 1) * (1 - slide)

                // Slide in and out: 1 is fully off to the slideFrom side,
                // 0 in place. Fades along the way, since the window clips
                // cards past its edges.
                property real slide: root.slideFrom === "none" ? 0 : 1
                transform: Translate {
                    x: card.slide * (root.slideFrom === "left" ? -card.width
                                   : root.slideFrom === "right" ? card.width : 0)
                    y: card.slide * (root.slideFrom === "top" ? -card.height
                                   : root.slideFrom === "bottom" ? card.height : 0)
                }
                Component.onCompleted: if (slide > 0) slideIn.start()
                NumberAnimation on slide {
                    id: slideIn
                    running: false
                    to: 0
                    duration: 200 * root.durationScale
                    easing.type: Easing.OutCubic
                }

                // Slide out, then run done (which removes the card).
                function leave(done) {
                    if (root.slideFrom === "none") return done()
                    slideIn.stop()
                    slideOut.done = done
                    slideOut.start()
                }
                SequentialAnimation {
                    id: slideOut
                    property var done: () => {}
                    NumberAnimation {
                        target: card
                        property: "slide"
                        to: 1
                        duration: 150 * root.durationScale
                        easing.type: Easing.InCubic
                    }
                    ScriptAction { script: slideOut.done() }
                }
                beforeRemove: done => leave(() => root.cardLeft(done))

                Behavior on y {
                    enabled: root.slideMoves
                    NumberAnimation { duration: 150 * root.durationScale; easing.type: Easing.OutCubic }
                }
                Behavior on height {
                    enabled: root.slideMoves
                    NumberAnimation { id: resize; duration: 150 * root.durationScale; easing.type: Easing.OutCubic }
                }
                Behavior on scale {
                    enabled: root.slideMoves
                    NumberAnimation { duration: 150 * root.durationScale; easing.type: Easing.OutCubic }
                }


                Timer {
                    readonly property real timeout: card.notification.expireTimeout > 0
                        ? card.notification.expireTimeout : Settings.notifications.timeout * 1000
                    running: !card.critical && !card.containsMouse
                    interval: timeout
                    onTriggered: card.leave(() => root.cardLeft(() => NotificationStore.hideToast(card.notification)))
                }
            }
        }
    }
}
