# vicshell

A desktop shell for [Hyprland](https://hypr.land), built with
[Quickshell](https://quickshell.org): a bar with popup widgets, an app
launcher, notifications, screen capture, a password manager front end and the
session's authentication prompts, all themed from one set of palettes.

My Hyprland config lives at
[FranciscoAVD/hyprland](https://github.com/FranciscoAVD/hyprland).

## Features

- **Bar** on any screen edge, floating or stuck. Starts with the Arch logo
  (opens the launcher), the workspaces, open apps and the tray, has the date
  and time in the middle, and ends with the other widgets, the widgets
  button, settings and power menu.
- **Power menu**: lock, log out, restart and shut down, in an overlay over
  the whole screen. Mouse, or arrows and Enter; Esc closes it.
- **Widgets**, each a button with a popup, either on the bar or in the
  drawer: left off the bar, and opened from the widget launcher. By default
  status widgets (open apps, tray, system, network, notifications) sit on
  the bar and tools are in the drawer; a recording or a ringing alarm brings
  its widget out onto the bar. Each can be moved or turned off in Settings ›
  Widgets:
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
  - **Containers**: Docker's containers. Start, stop, restart, pause and
    delete them, open their published ports in the browser, and follow logs
    or get a shell in a terminal. Make new ones from templates: Postgres,
    Redis, MySQL, MongoDB, Mailpit, CloudBeaver (DBeaver in the browser), or
    your own. See [Container templates](#container-templates).
  - **Alarms and timers**.
  - **Open apps**: an icon for each app with a window open. Click to go to
    it, or to pick between its windows; right click to also close them.
  - **Tray**: the icons of apps running in the background, each opening its
    menu.
  - **Notifications**: a notification center with do not disturb.
- **App launcher**: search installed apps. Results show as a list or a
  4-column grid (Settings › Apps).
- **Widget launcher** (the bar's widgets button): search the bar's widgets,
  on the bar or in the drawer, and open one. List or grid (Settings ›
  Widgets).
- **Notifications**: vicshell is the session's notification server.
- **Authentication prompts**: vicshell is the polkit agent (pkexec, admin
  actions in apps, mounting drives) and GPG's pinentry. Both share one
  prompt.
- **Login screen**: a greetd greeter in the shell's look: the time, your
  users, a password field and suspend, restart and shut down, over the active
  palette's wallpaper. It follows your palette, font and sizes. See
  [Login screen](#login-screen).
- **Lock screen**: the login screen's look over the session, unlocked with
  your password (PAM's `login` service). It uses Wayland's session lock, so
  the screen stays covered even if the shell dies. Lock from the power menu
  or over IPC. With [hypridle](https://wiki.hypr.land/Hypr-Ecosystem/hypridle/)
  installed it also locks when idle and before suspend, as set on the
  settings window's Lock page: vicshell runs hypridle itself, with a config it
  writes to `~/.local/state/vicshell/hypridle.conf` (don't start another).
- **Settings window**: appearance (palette, font, text size, backgrounds,
  border width, corner radius), bar position, date and time, locking,
  notifications, widgets, and default apps. Default apps are the terminal, browser, file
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
- Containers: `docker`, usable without sudo; for templates, `docker-compose`
  and `ss` (iproute2)
- Authentication: polkit
- Login screen: `greetd`
- Locking when idle and before suspend: `hypridle`

A widget whose tools are missing just shows nothing useful. Turn it off in
Settings › Widgets.

## Install

Clone it to `/usr/local/share/vicshell`, owned by you, where other users
(the login screen's) can read it, and start it by its path:

```sh
sudo install -d -o "$USER" -g "$(id -gn)" /usr/local/share/vicshell
git clone https://github.com/FranciscoAVD/vicshell /usr/local/share/vicshell
qs -p /usr/local/share/vicshell
```

In Hyprland, start it at login (`qs -p /usr/local/share/vicshell`), and
don't run another notification daemon or polkit agent alongside it.

Your own files stay in your home: settings and alarms in
`~/.local/state/vicshell`, palettes in `~/.config/vicshell/palettes.json`,
container templates in `~/.config/vicshell/containers`, wallpapers in
`~/Pictures/Wallpapers`.

For GPG passphrase prompts, point gpg-agent at the pinentry and reload it:

```sh
echo "pinentry-program /usr/local/share/vicshell/scripts/pinentry" >> ~/.gnupg/gpg-agent.conf
gpg-connect-agent reloadagent /bye
```

Without a Wayland session or a running vicshell, it runs the system pinentry
instead.

## IPC

vicshell binds no keys itself. Its popups and actions are IPC calls, for
Hyprland or scripts to run:

```sh
qs ipc -p /usr/local/share/vicshell call <target> <function>
```

| Target | Functions |
|---|---|
| `launcher` | `toggle`, `open` |
| `settings` | `toggle` |
| `widgets` | `toggle`, `open` (the widget launcher), `popup <widget>` (open a widget's popup) |
| `palettes` | `toggle` (editor), `create` (new palette) |
| `calendar`, `claude`, `system`, `network`, `clipboard`, `containers`, `windows`, `tray` | `toggle` |
| `pass` | `toggle`, `lock` |
| `power` | `toggle`, `open` (the power menu) |
| `lock` | `lock` (the lock screen; only the password unlocks), `isLocked` |
| `notifications` | `toggle`, `toggleDnd`, `clear` |
| `capture` | `screenshot` (pick what to shoot), `screen`, `record`, `stop` |
| `alarms` | `toggle`, `timer <minutes>`, `ringNow` |
| `greeter` | `sync` (copy the palette, wallpaper and settings for the login screen now) |
| `theme` | `cyclePalette`, `prevPalette` (within the genre), `cycleGenre`, `prevGenre`, `getPalette`, `cycleFont`, `prevFont`, `getFont` |

`qs ipc -p /usr/local/share/vicshell show` lists them all.

## Login screen

`greeter.qml` is a second entry point: a login screen for
[greetd](https://sr.ht/~kennylevinsen/greetd/), run in a Hyprland of its
own. It lists the users with a login shell (UID 1000 and up) and remembers
who logged in last. Logging in starts Hyprland.

greetd runs it as its own `greeter` user, straight from the repo, which is
why the repo lives in `/usr/local/share/vicshell` rather than in your home.
To set it up:

```sh
sudo pacman -S greetd
sudo /usr/local/share/vicshell/scripts/install-greeter
sudo systemctl enable greetd   # replaces your current login (tty or other manager)
```

The script checks that the `greeter` user can read the repo, and writes
`/etc/greetd/config.toml` (keeping the old one as `config.toml.bak`) and
`/etc/greetd/hyprland.lua`, which runs the repo's `greeter.qml`. Since the
login screen runs the repo as it is, changes reach it at its next start,
finished or not. The script also makes
`/var/lib/vicshell-greeter`, owned by you, where the running vicshell copies
your palette, wallpaper and settings whenever they change, so the login
screen matches.

To try it before enabling it, switch to a spare console (Ctrl+Alt+F3), log
in and run `sudo systemctl start greetd`. If it goes wrong, from a console:
`sudo systemctl disable --now greetd`.

To preview it inside your session, run `qs -p /usr/local/share/vicshell/greeter.qml`:
without greetd every password is wrong, and Esc quits.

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

## Container templates

The + in the Containers popup makes a container from a template, which is a
[Compose file](https://docs.docker.com/reference/compose-file/). The included
ones are in the repo's `containers/`. Put yours in
`~/.config/vicshell/containers/<name>.yaml`; one with an included one's file
name replaces it. To start from an included one, copy it there.

The form's answers reach the file as variables: `${HOST}` (`127.0.0.1`, or
`0.0.0.0` with Publish on), `${PORT}` and `${PASSWORD}`. The name becomes the
Compose project, `${COMPOSE_PROJECT_NAME}`. An `x-vicshell` block, which
Compose ignores, says how to list it and what to ask for:

```yaml
x-vicshell:
  name: Postgres                # shown in the list
  detail: SQL database          # what it is, below the name
  port: ${PORT:-5432}           # the default; leave out if it has no port
  password: ${PASSWORD:-dev}    # the default; leave out if it has none
  url: &url postgres://postgres:${PASSWORD:-dev}@127.0.0.1:${PORT:-5432}/postgres

services:
  postgres:
    image: postgres:18
    ports:
      - "${HOST:-127.0.0.1}:${PORT:-5432}:5432"
    labels:
      vicshell.url: *url        # adds "Copy connection URL"
```

Write `${HOST:-127.0.0.1}:` in front of published ports: without it Docker
opens them to the whole network, whatever the form says.

The included templates share a Docker network, `vicshell`, which is made the
first time you create a container. On it, containers reach each other by name
and standard port, whatever port they're published on: in CloudBeaver (log in
as `cbadmin`), a Postgres named `shop` is at host `shop`, port 5432. To put
yours on it too, add:

```yaml
networks:
  default:
    name: vicshell
    external: true
```

To use one of these files without vicshell, run `docker network create
vicshell` first.

## Layout

```
shell.qml         entry point: the bar, windows and services
greeter.qml       entry point of the login screen (greetd)
config/           singletons: settings, theme, sizes, and services
                  (clipboard, pass, network, system, containers, alarms, …)
components/       shared controls (buttons, fields, selects, …)
modules/          windows: bar and its popups, launcher, notifications,
                  power menu, capture, settings, auth prompts, login and lock
                  screens (sharing modules/login), integrations
scripts/          helpers: pinentry, Claude usage, KDE colours,
                  install-greeter, …
containers/       container templates (Compose files)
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
   components, and whether it starts in the `drawer`. Set `atStart` to put
   it after the workspaces, and `available` and `attention` if it needs
   them; those two are live bindings.
