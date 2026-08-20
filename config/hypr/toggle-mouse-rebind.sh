#!/bin/bash
STATE_FILE="/tmp/mouse_rebind_active"

if [ -f "$STATE_FILE" ]; then
    hyprctl keyword unbind ",mouse:275"
    hyprctl keyword unbind ",mouse:276"
    rm "$STATE_FILE"
    notify-send "Mouse rebinds OFF"
else
    hyprctl keyword bind ",mouse:275,exec,wtype o"
    hyprctl keyword bind ",mouse:276,exec,wtype p"
    touch "$STATE_FILE"
    notify-send "Mouse rebinds ON"
fi
