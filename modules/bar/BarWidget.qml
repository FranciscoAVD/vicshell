import QtQuick

// One bar widget, as listed in BarWidgets: everything the bar, the widget
// launcher and Settings > Widgets need to know about it.
QtObject {
    // Its id in settings.json (bar.widgets, bar.drawer) and Ui.openWidget.
    required property string key
    required property string name
    // One line, for the widget launcher.
    property string detail
    // Icons.*, for its heading in Settings > Widgets.
    property string icon
    // Its bar button (an IconButton), its popup (a BarPopup) and its own
    // rows in Settings > Widgets, if it has any.
    property Component button
    property Component popup
    property Component settings: null
    // Default: in the drawer (off the bar, opened from the widget launcher).
    property bool drawer: false
    // Live: whether it has anything to show (pass: a store), and whether it
    // needs attention (recording, an alarm ringing), which brings it out of
    // the drawer onto the bar.
    property bool available: true
    property bool attention: false
    // When it needs attention, in words, for Settings > Widgets'
    // "In the drawer" ("while recording").
    property string attentionNote: ""
    // Sits at the start of the bar, after the workspaces, rather than with
    // the other widgets at its end.
    property bool atStart: false
    // Always on and not in the bar's widget column (the calendar, opened
    // from the date in the middle of the bar).
    property bool fixed: false
}
