#!/usr/bin/env bash
#
# Recover the mouse after a USB dropout, without unplugging it.
#
# The Glorious Model O (SINOWEALTH 258a:0036) intermittently drops off the
# bus. The kernel usually re-enumerates it fine, but sometimes the new
# device comes back with NO driver bound to its HID interfaces, and the
# mouse stays dead until it is physically replugged. This unbinds and
# rebinds it at the USB level, which is the software equivalent of a replug.
#
# Bound to SUPER+ALT+M in config/caelestia/hypr-user.lua.
#
# Needs root for the sysfs writes. To make the keybind work without a
# password prompt, add via `sudo visudo -f /etc/sudoers.d/reset-mouse`:
#
#   dlg03 ALL=(root) NOPASSWD: /home/dlg03/dotfiles/config/hypr/reset-mouse.sh
#
# Diagnosing the underlying dropouts:
#   journalctl -k -b | grep -E 'usb 1-2|error=-71'
# Repeated `error=-71` (EPROTO) means a physical-layer fault -- cable,
# connector or the mouse controller -- not something software can fix. On
# the Model O the braided cable's strain relief at the mouse end is the
# usual culprit.

set -euo pipefail

VID="258a"
PID="0036"
NAME="Glorious Model O"

notify() { command -v notify-send >/dev/null && notify-send "$@" || echo "$*"; }

# Find the device's bus path (e.g. "1-2"). It is looked up by VID:PID rather
# than hardcoded, because the USB device number changes on every re-enumerate.
dev=""
for d in /sys/bus/usb/devices/*/; do
    [[ -r "$d/idVendor" && -r "$d/idProduct" ]] || continue
    if [[ "$(cat "$d/idVendor")" == "$VID" && "$(cat "$d/idProduct")" == "$PID" ]]; then
        dev="$(basename "$d")"
        break
    fi
done

if [[ -z "$dev" ]]; then
    notify -u critical "Mouse reset failed" "$NAME ($VID:$PID) is not on the USB bus at all. Check the cable."
    exit 1
fi

# Re-exec under sudo if needed.
if [[ $EUID -ne 0 ]]; then
    exec sudo -n "$0" "$@"
fi

echo "$dev" > /sys/bus/usb/drivers/usb/unbind 2>/dev/null || true
sleep 1
echo "$dev" > /sys/bus/usb/drivers/usb/bind

sleep 1
# Confirm a driver actually attached this time.
bound=0
for i in /sys/bus/usb/devices/"$dev"/"$dev":*/; do
    [[ -e "$i/driver" ]] && bound=1
done

if [[ $bound -eq 1 ]]; then
    notify "Mouse reset" "$NAME rebound on $dev"
else
    notify -u critical "Mouse reset incomplete" "$NAME re-enumerated on $dev but no driver attached. Replug it."
    exit 1
fi
