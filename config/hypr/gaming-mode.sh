#!/bin/bash
# Toggle "gaming mode": kill the caelestia shell and disable eye-candy /
# battery-hungry effects for maximum in-game performance.
# See https://wiki.hypr.land/Configuring/Advanced%20and%20Cool/Performance/
STATE_FILE="/tmp/gaming_mode_active"

if [ -f "$STATE_FILE" ]; then
    # --- Gaming mode OFF: restore normal desktop ---
    # Reload re-reads the config, restoring animations, blur, shadows and
    # allow_tearing to their configured defaults in one shot.
    hyprctl reload
    # Bring the shell back.
    caelestia shell -d
    rm "$STATE_FILE"
    notify-send "🎮 Gaming mode OFF" "Shell restored, effects re-enabled"
else
    # --- Gaming mode ON: strip everything that costs frames ---
    caelestia shell -k                                  # stop the desktop shell
    hyprctl --batch "\
        keyword animations:enabled 0;\
        keyword decoration:blur:enabled false;\
        keyword decoration:shadow:enabled false"        # blur/shadow: wiki 'Useful Optimizations'
    touch "$STATE_FILE"
    notify-send "🎮 Gaming mode ON" "Shell off, animations/blur/shadow off"
fi
