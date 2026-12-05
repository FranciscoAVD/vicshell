#!/bin/sh
# Send a test notification over D-Bus (no notify-send needed).
#   test-notification.sh low|normal|critical
# Bound to SUPER + ALT + 1/2/3 in ~/.config/hypr/conf/keybinds.lua.

case "$1" in
    low)      byte=0; summary="Low urgency";      body="A quiet test notification." ;;
    normal)   byte=1; summary="Normal urgency";   body="A regular test notification." ;;
    critical) byte=2; summary="Critical urgency"; body="Stays on screen until dismissed." ;;
    *) echo "usage: $0 low|normal|critical" >&2; exit 1 ;;
esac

exec gdbus call --session \
    --dest org.freedesktop.Notifications \
    --object-path /org/freedesktop/Notifications \
    --method org.freedesktop.Notifications.Notify \
    -- "vicshell" 0 "" "$summary" "$body" '[]' "{\"urgency\": <byte $byte>}" -1
