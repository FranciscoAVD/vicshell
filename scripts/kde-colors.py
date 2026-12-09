#!/usr/bin/env python3
"""Turn a vicshell palette into a KDE colour scheme, so KDE/Qt apps (Dolphin,
the KDE file dialogs) match the shell. Run by modules/integration/KdeColors.qml
whenever the palette changes.

Usage: kde-colors.py '<palette JSON>'   (Theme.activePalette: camelCased keys)

- Writes ~/.local/share/color-schemes/Vicshell.colors (pickable in KDE's
  colour settings too).
- Copies its colour groups into ~/.config/kdeglobals, which is what running
  apps read, keeping every other setting there, and selects the scheme.
- Tells running KDE apps to reload their colours (KGlobalSettings signal).

Qt apps only read kdeglobals with the KDE platform theme
(QT_QPA_PLATFORMTHEME=kde, set in Hyprland's env.lua).
"""

import configparser
import json
import os
import subprocess
import sys

NAME = "Vicshell"


def rgb(hex_color):
    h = hex_color.lstrip("#")[:6]
    return ",".join(str(int(h[i:i + 2], 16)) for i in (0, 2, 4))


def scheme(p):
    """The scheme's groups: { section: { key: "r,g,b" } }."""

    def group(bg, alt, fg, inactive=None, active=None):
        return {
            "BackgroundNormal": rgb(bg),
            "BackgroundAlternate": rgb(alt),
            "ForegroundNormal": rgb(fg),
            "ForegroundInactive": rgb(inactive or p["mutedForeground"]),
            "ForegroundActive": rgb(active or p["primary"]),
            "ForegroundLink": rgb(p["primary"]),
            "ForegroundVisited": rgb(p["secondary"]),
            "ForegroundNegative": rgb(p["destructive"]),
            # Palettes have no warning/success colours; chart-2 and chart-5
            # are a yellow-ish and a green-ish in most of them.
            "ForegroundNeutral": rgb(p["chart2"]),
            "ForegroundPositive": rgb(p["chart5"]),
            "DecorationFocus": rgb(p["ring"]),
            "DecorationHover": rgb(p["primary"]),
        }

    g = {
        # Window chrome and side panels (e.g. Dolphin's Places), like the
        # settings window's sidebar
        "Colors:Window": group(p["sidebar"], p["card"], p["sidebarForeground"]),
        # Content: file views, lists, text fields
        "Colors:View": group(p["background"], p["card"], p["foreground"]),
        "Colors:Button": group(p["muted"], p["accent"], p["foreground"]),
        "Colors:Selection": group(p["primary"], p["primary"], p["primaryForeground"],
                                  inactive=p["primaryForeground"], active=p["primaryForeground"]),
        "Colors:Tooltip": group(p["popover"], p["card"], p["popoverForeground"]),
        "Colors:Complementary": group(p["card"], p["muted"], p["cardForeground"]),
        "Colors:Header": group(p["sidebar"], p["card"], p["sidebarForeground"]),
        "Colors:Header][Inactive": group(p["sidebar"], p["card"], p["mutedForeground"]),
        "ColorEffects:Disabled": {
            "Color": rgb(p["muted"]), "ColorAmount": "0", "ColorEffect": "0",
            "ContrastAmount": "0.65", "ContrastEffect": "1",
            "IntensityAmount": "0.1", "IntensityEffect": "2",
        },
        "ColorEffects:Inactive": {
            "ChangeSelectionColor": "true", "Color": rgb(p["muted"]), "ColorAmount": "0.025",
            "ColorEffect": "2", "ContrastAmount": "0.1", "ContrastEffect": "2",
            "Enable": "false", "IntensityAmount": "0", "IntensityEffect": "0",
        },
        "WM": {
            "activeBackground": rgb(p["sidebar"]),
            "activeBlend": rgb(p["sidebarForeground"]),
            "activeForeground": rgb(p["sidebarForeground"]),
            "inactiveBackground": rgb(p["sidebar"]),
            "inactiveBlend": rgb(p["mutedForeground"]),
            "inactiveForeground": rgb(p["mutedForeground"]),
        },
    }
    return g


def parser():
    c = configparser.RawConfigParser(delimiters=("=",), strict=False, interpolation=None)
    c.optionxform = str  # KDE keys are case-sensitive
    return c


def write(c, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = path + ".tmp"
    with open(tmp, "w") as f:
        c.write(f, space_around_delimiters=False)
    os.replace(tmp, path)


def main():
    p = json.loads(sys.argv[1])
    groups = scheme(p)
    home = os.path.expanduser("~")
    data = os.environ.get("XDG_DATA_HOME") or os.path.join(home, ".local/share")
    config = os.environ.get("XDG_CONFIG_HOME") or os.path.join(home, ".config")

    # The scheme file
    s = parser()
    for section, values in groups.items():
        s[section] = values
    s["General"] = {"ColorScheme": NAME, "Name": NAME}
    s["KDE"] = {"contrast": "4"}
    write(s, os.path.join(data, "color-schemes", f"{NAME}.colors"))

    # kdeglobals: replace the colour groups, keep everything else
    path = os.path.join(config, "kdeglobals")
    k = parser()
    k.read(path)
    for section in [x for x in k.sections() if x.startswith(("Colors:", "ColorEffects:"))]:
        k.remove_section(section)
    for section, values in groups.items():
        if section == "WM":
            if not k.has_section("WM"):
                k.add_section("WM")
            k["WM"].update(values)
        else:
            k[section] = values
    if not k.has_section("General"):
        k.add_section("General")
    k["General"]["ColorScheme"] = NAME
    write(k, path)

    # Running KDE apps reload their palette (KGlobalSettings: PaletteChanged)
    subprocess.run(["dbus-send", "--session", "--type=signal", "/KGlobalSettings",
                    "org.kde.KGlobalSettings.notifyChange", "int32:0", "int32:0"],
                   check=False, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


if __name__ == "__main__":
    main()
