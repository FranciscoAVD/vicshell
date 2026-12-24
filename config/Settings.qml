pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// The user's choices, persisted to $XDG_STATE_HOME/vicshell/settings.json
// (~/.local/state by default; $VICSHELL_STATE_DIR replaces the folder, as
// the login screen does to read a copy, see GreeterSync). This is the only
// place that owns them: UI and IPC write here, everything else binds to it.
//
// The JsonAdapter's properties are the schema: defaults live here, the file
// only holds overrides. To add an option, add a property to the right
// JsonObject, read it where it's used and add an editor to a config page.
// Choices are stored by name (not index) so reordering lists is safe.
Singleton {
    id: root

    readonly property string dir: Quickshell.env("VICSHELL_STATE_DIR") ||
        (Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME") + "/.local/state")
        + "/vicshell"

    // The saved choices are in (or there are none). Until then the maps
    // (bar.widgets, bar.drawer) read as empty.
    property bool loaded: false

    property alias appearance: adapter.appearance
    property alias clock: adapter.clock
    property alias calendar: adapter.calendar
    property alias bar: adapter.bar
    property alias notifications: adapter.notifications
    property alias alarms: adapter.alarms
    property alias clipboard: adapter.clipboard
    property alias pass: adapter.pass
    property alias capture: adapter.capture
    property alias system: adapter.system
    property alias launcher: adapter.launcher
    property alias idle: adapter.idle

    // Days in week order, Sunday = 0 as in Date.getDay(): [1, ..., 6, 0]
    // when weeks start on Monday, [0, ..., 6] when on Sunday.
    readonly property var weekDays: clock.weekStart === "sunday"
        ? [0, 1, 2, 3, 4, 5, 6] : [1, 2, 3, 4, 5, 6, 0]

    FileView {
        path: root.dir + "/settings.json"
        // Load before anything renders, so defaults never flash on startup.
        blockLoading: true
        // Hand edits to the file apply live; UI changes are written back.
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoaded: root.loaded = true
        onLoadFailed: root.loaded = true

        JsonAdapter {
            id: adapter

            property JsonObject appearance: JsonObject {
                property string palette: "Default Dark"
                property string font: "JetBrainsMono Nerd Font"
                property string border: "base"  // base (2px) | thin (1px), see Look.borderWidths
                // Text and icon sizes: sm | base | md | lg, see Theme.typeScales
                property string textScale: "base"
                // Corner radius of the bar, popups and windows in px (0, 4,
                // 8, 12 or 16); see Look.radius. Hyprland reads it from
                // this file for window rounding (hypr/conf/look-and-feel.lua),
                // so it stays a plain number.
                property int cornerRadius: 8
                // How see-through the shell's backgrounds are (bar, popups,
                // notifications, settings window); text and borders stay
                // opaque: solid | subtle | translucent | glass, see
                // Theme.backgroundOpacities
                property string background: "solid"
            }
            property JsonObject clock: JsonObject {
                property bool use24h: true
                // Qt date format string, see DateFormatSelect for the presets
                property string dateFormat: "ddd MMM dd"
                // First day of the week, for the calendar, alarm repeat days
                // and the AI widget's week: monday | sunday
                property string weekStart: "monday"
            }
            property JsonObject calendar: JsonObject {
                property string reform: "1752"     // cal --reform: 1752 | gregorian | julian
                property bool showPrevious: false  // show the month before alongside
                property bool showNext: false      // show the month after alongside
            }
            property JsonObject notifications: JsonObject {
                property bool doNotDisturb: false  // hide toasts; notifications still collect
                // Where toasts appear: top|bottom + -left|-center|-right
                property string position: "top-right"
                // spread: one after another | stack: piled, fanned out on hover
                property string layout: "spread"
                // Seconds a toast stays when the app doesn't set its own timeout
                property int timeout: 5
                // Side toasts slide in from and out to:
                // auto (nearest screen edge) | left | right | top | bottom | none
                property string animation: "auto"
                // Speed of the slide in/out: slow | normal | fast
                property string animationSpeed: "normal"
            }
            property JsonObject bar: JsonObject {
                property string position: "bottom"  // top | bottom | left | right
                property bool floating: true        // false: flush with the screen edge
                // Per widget, by key (see modules/bar/BarWidgets.qml, which
                // has the defaults): whether it's on, and whether it lives in
                // the drawer rather than on the bar.
                property var widgets: ({})
                property var drawer: ({})
            }
            // How the launchers show their results: list | grid.
            property JsonObject launcher: JsonObject {
                property string apps: "list"
                property string widgets: "list"
            }
            // Locking (modules/lock) when idle and before suspend, through
            // hypridle (see modules/integration/Idle.qml).
            property JsonObject idle: JsonObject {
                // Minutes without input before locking; 0 never locks.
                // The screens turn off a minute after.
                property int lockMinutes: 10
                // Lock before suspending, so it wakes up locked.
                property bool lockBeforeSleep: true
            }
            property JsonObject capture: JsonObject {
                // Record desktop audio with screen recordings.
                property bool recordAudio: false
            }
            property JsonObject clipboard: JsonObject {
                // Record copies with cliphist while the shell runs.
                property bool record: true
                // Entries cliphist keeps; older ones are dropped.
                property int maxItems: 500
            }
            property JsonObject pass: JsonObject {
                // Seconds before a copied password or username is cleared
                // from the clipboard (unless something else was copied
                // since); 0 keeps it.
                property int clearSeconds: 45
            }
            property JsonObject alarms: JsonObject {
                property int snoozeMinutes: 5
                // Looped while an alarm or timer rings
                property string sound: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
                property int recentTimers: 6  // recent durations kept in the timer tab
            }
            property JsonObject system: JsonObject {
                property string temperatureUnit: "celsius"  // celsius | fahrenheit
                property int warnAt: 90       // % at which usage bars turn red
                property int refreshSeconds: 2
            }
        }
    }
}
