# vicshell

A desktop shell for [Hyprland](https://hypr.land), built with
[Quickshell](https://quickshell.org): a bar with popup widgets, an app
launcher, notifications, screen capture, a password manager front end and the
session's authentication prompts, all themed from one set of palettes.

My Hyprland config, which binds its keys, lives at
[FranciscoAVD/hyprland](https://github.com/FranciscoAVD/hyprland).

## Features

- **Bar** on any screen edge, floating or stuck. Starts with the Arch logo
  (opens the launcher) and the workspaces, has the date and time in the
  middle, and ends with the widgets, the widgets button, settings and power
  menu.
- **Widgets**, each a button with a popup, either on the bar or in the
  drawer: left off the bar, and opened from the widget launcher (the widgets
  button, or Super+W). By default status widgets (system,
  network, notifications) sit on the bar and tools are in the drawer; a
  recording or a ringing alarm brings its widget out onto the bar. Each can
  be moved or turned off in Settings › Widgets:
  - **AI**: Claude Code's current model and this week's token use, read from
    local transcripts.
  - **System**: CPU, memory, disk and GPU use and temperatures.
  - **Network**: connection, Wi-Fi networks and traffic, through NetworkManager.
  - **Screen capture**: screenshots of a region, window or screen, and screen
    recordings.
  - **Clipboard**: history (cliphist) with search and image thumbnails.
  - **Passwords**: a front end for [pass](https://www.passwordstore.org).
    Search, copy a password or username, add (generated or typed), edit in a
    terminal, rename or move, and delete. Copies skip the clipboard history
    and clear after a set time. Lock makes gpg-agent forget the passphrase.
  - **Alarms and timers**.
  - **Notifications**: a notification center with do not disturb.
- **App launcher**: search installed apps. Results show as a list or a
  4-column grid (Settings › Apps).
- **Widget launcher** (Super+W, or the bar's widgets button): search the
  bar's widgets, on the bar or in the drawer, and open one. List or grid
  (Settings › Widgets).
- **Notifications**: vicshell is the session's notification server.
- **Authentication prompts**: vicshell is the polkit agent (pkexec, admin
  actions in apps, mounting drives) and GPG's pinentry. Both share one
  prompt.
- **Settings window**: appearance (palette, font, text size, backgrounds,
  border width, corner radius), bar position, date and time, notifications,
  widgets, and default apps. Default apps are the terminal, browser, file
  manager and text editor, set through the freedesktop standards, so other
  programs use them too.
- **Theming**: palettes in `palettes.json`, editable in a palette editor.
  KDE/Qt apps follow the active palette. Hyprland's window rounding follows
  the corner radius setting.

## Requirements

- Hyprland and Quickshell
- A Nerd Font (JetBrainsMono Nerd Font by default)
- `python3`, plus `gdbus` (glib2), which is used for notifications
- Default apps: `xdg-utils`, `xdg-terminal-exec`, `gtk-launch` (gtk3)
- Clipboard: `wl-clipboard`, `cliphist`
- Screen capture: `grim`, `gpu-screen-recorder`
- Network: NetworkManager (`nmcli`)
- System: `nvidia-smi` for NVIDIA GPU stats
- Alarms: `ffplay` (ffmpeg)
- Passwords: `pass`, `gnupg`
- Authentication: polkit

A widget whose tools are missing just shows nothing useful. Turn it off in
Settings › Widgets.

## Install

Clone it to `/usr/local/share/vicshell`, owned by you, and start it by its path:

```sh
sudo install -d -o "$USER" -g "$(id -gn)" /usr/local/share/vicshell
git clone https://github.com/FranciscoAVD/vicshell /usr/local/share/vicshell
qs -p /usr/local/share/vicshell
```

In Hyprland, start it at login (`qs -p /usr/local/share/vicshell`), and
don't run another notification daemon or polkit agent alongside it.

Your own files stay in your home: settings and alarms in
`~/.local/state/vicshell`, palettes in `~/.config/vicshell/palettes.json`,
wallpapers in `~/Pictures/Wallpapers`.

For GPG passphrase prompts, point gpg-agent at the pinentry and reload it:

```sh
echo "pinentry-program /usr/local/share/vicshell/scripts/pinentry" >> ~/.gnupg/gpg-agent.conf
gpg-connect-agent reloadagent /bye
```

Without a Wayland session or a running vicshell, it runs the system pinentry
instead.

## Keybinds

vicshell binds no keys itself. Its popups and actions are IPC calls that
Hyprland binds to keys:

```sh
qs ipc -p /usr/local/share/vicshell call <target> <function>
```

| Target | Functions |
|---|---|
| `launcher` | `toggle`, `open` |
| `settings` | `toggle` |
| `widgets` | `toggle`, `open` (the widget launcher), `popup <widget>` (open a widget's popup) |
| `palettes` | `toggle` (editor), `create` (new palette) |
| `calendar`, `claude`, `system`, `network`, `clipboard`, `alarms` | `toggle` |
| `pass` | `toggle`, `lock` |
| `notifications` | `toggle`, `toggleDnd`, `clear` |
| `capture` | `screenshot` (pick what to shoot), `screen`, `record`, `stop` |
| `alarms` | `timer <minutes>`, `ringNow` |
| `theme` | `cyclePalette`, `prevPalette` (within the genre), `cycleGenre`, `prevGenre`, `getPalette`, `cycleFont`, `prevFont`, `getFont` |

`qs ipc -p /usr/local/share/vicshell show` lists them all.

## Settings

Settings are saved to `$XDG_STATE_HOME/vicshell/settings.json`
(`~/.local/state` by default), and the repo holds only defaults. Alarms are
kept next to them.

Your palettes are in `~/.config/vicshell/palettes.json`. Until you save
one, the defaults in the repo's `palettes.json` are used; the first save
copies them all to your file, which from then on is the only one read.
Delete it to go back to the defaults.

Palettes are grouped by genre, which is also how wallpapers are kept: one
folder per genre in `~/Pictures/Wallpapers` (for example
`~/Pictures/Wallpapers/Berserk`). In the file each genre lists its
palettes, in the order they cycle; a palette's `wallpaper` is a file in its
genre's folder:

```json
{
  "genres": [
    {
      "name": "Berserk",
      "palettes": [
        { "name": "Red", "wallpaper": "berserk-red.jpg", "colors": { "background": "#0d0d0d", … } }
      ]
    }
  ]
}
```

A palette's name is unique within its genre; elsewhere (Settings, `theme
getPalette`) it goes by its full name, "Berserk Red". `colors` are shadcn's
theme variables (see `config/Theme.qml`). The palette editor edits all of it.
New palettes (the + by Appearance › Theme) start from the theme in use;
saving one in a new genre creates its folder.

## Layout

```
shell.qml         entry point: the bar, windows and services
config/           singletons: settings, theme, sizes, and services
                  (clipboard, pass, network, system, alarms, …)
components/       shared controls (buttons, fields, selects, …)
modules/          windows: bar and its popups, launcher, notifications,
                  capture, settings, auth prompts, integrations
scripts/          helpers: pinentry, Claude usage, KDE colours, …
palettes.json     default colour palettes
```

### Adding a bar widget

Every bar widget is listed once, in `modules/bar/BarWidgets.qml`. The bar,
the widget launcher and Settings › Widgets are all built from that list. To
add one:

1. In `modules/bar/components/`, write its button (`<Name>Button.qml`, an
   `IconButton`) and its popup (`<Name>Popup.qml`, a `BarPopup`). If it has
   settings, also write `<Name>Settings.qml`, holding its `SettingRow`s.
2. Add a `BarWidget` to `BarWidgets.all`, where it should appear. Give it a
   `key`, `name`, `detail` and `icon`, its `button`, `popup` and `settings`
   components, and whether it starts in the `drawer`. Set `available` and
   `attention` if it needs them; they're live bindings.
