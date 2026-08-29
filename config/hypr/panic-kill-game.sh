#!/usr/bin/env bash
#
# Panic button: kill the game and anything holding the session hostage.
#
# Bound to SUPER+SHIFT+K in hypr-user.lua.
#
# This works in the exact failure seen with CS2: the game segfaults, Xwayland
# aborts, and every X11 window dies -- but *Hyprland itself survives*, so its
# keybinds still fire. Killing the game lets Xwayland respawn and gives the
# session back without a reboot.
#
# If the compositor itself is genuinely wedged, keybinds won't fire either.
# Use the TTY route instead: Ctrl+Alt+F2, log in, then run this script.

set -uo pipefail

log() { command -v notify-send >/dev/null && notify-send "$@" || echo "$*"; }

killed=""
for p in cs2 gamescope steamwebhelper; do
    if pgrep -x "$p" >/dev/null; then
        pkill -TERM -x "$p" && killed+="$p "
    fi
done

# Give them a moment to exit cleanly, then insist.
sleep 2
for p in cs2 gamescope; do
    pgrep -x "$p" >/dev/null && pkill -KILL -x "$p"
done

if [[ -n "$killed" ]]; then
    log "Panic kill" "Killed: $killed"
else
    log "Panic kill" "Nothing to kill (no cs2/gamescope running)"
fi
