#!/usr/bin/env bash
#
# Recover the mouse after a USB dropout, without unplugging it.
#
# The Glorious Model O (SINOWEALTH 258a:0036) intermittently falls off the
# bus. The kernel usually re-enumerates it, but sometimes the device comes
# back with NO driver bound to its HID interfaces and stays dead. This
# unbinds and rebinds it at the USB level, which fixes that specific case.
#
# SCOPE: this does NOT cut VBUS, so it cannot cold-boot the mouse's
# microcontroller the way a physical replug does. If the MCU is wedged, or
# the connector has lost contact, only replugging works. Recurring
# `error=-71` (EPROTO) in `journalctl -k` means a physical-layer fault --
# cable or controller -- which no amount of software can fix.
#
# Bound to SUPER+ALT+M in config/caelestia/hypr-user.lua.
#
# INSTALL (needed for the keybind to work without a password prompt):
#     ~/dotfiles/install.sh --install-mouse-fix
# That places a root-owned copy at /usr/local/bin/reset-mouse and grants it
# NOPASSWD in /etc/sudoers.d/reset-mouse. The copy must be root-owned:
# granting NOPASSWD to a script you can edit is passwordless root.

set -euo pipefail

VID="258a"
PID="0036"
NAME="Glorious Model O"
PRIV_PATH="/usr/local/bin/reset-mouse"

#-------------------------------------------------------------------------
# Privileged half. Re-entered via sudo; does only the sysfs writes.
#-------------------------------------------------------------------------
if [[ "${1:-}" == "--do-rebind" ]]; then
    dev="${2:-}"
    [[ -n "$dev" ]] || { echo "no device given" >&2; exit 2; }

    # Validate rather than trusting the argument, so a typo (or anything
    # else calling this) can't unbind an unrelated USB device.
    sysdev="/sys/bus/usb/devices/$dev"
    [[ -r "$sysdev/idVendor" && -r "$sysdev/idProduct" ]] || {
        echo "$dev is not a USB device" >&2; exit 2; }
    [[ "$(cat "$sysdev/idVendor")" == "$VID" && "$(cat "$sysdev/idProduct")" == "$PID" ]] || {
        echo "$dev is not $VID:$PID -- refusing" >&2; exit 2; }

    echo "$dev" > /sys/bus/usb/drivers/usb/unbind 2>/dev/null || true
    sleep 1
    echo "$dev" > /sys/bus/usb/drivers/usb/bind
    exit 0
fi

#-------------------------------------------------------------------------
# User half. Runs in the session, so notify-send reaches the session bus.
#-------------------------------------------------------------------------
notify() {
    if command -v notify-send >/dev/null; then notify-send "$@"; else echo "$*"; fi
}

# Look the device up by VID:PID: the bus path is stable but the USB device
# number changes on every re-enumeration, so it must not be hardcoded.
dev=""
for d in /sys/bus/usb/devices/*/; do
    [[ -r "$d/idVendor" && -r "$d/idProduct" ]] || continue
    if [[ "$(cat "$d/idVendor")" == "$VID" && "$(cat "$d/idProduct")" == "$PID" ]]; then
        dev="$(basename "$d")"
        break
    fi
done

if [[ -z "$dev" ]]; then
    notify -u critical "Mouse reset failed" \
        "$NAME ($VID:$PID) is not on the USB bus at all. Replug it / check the cable."
    exit 1
fi

# Prefer the installed root-owned copy; fall back to self when already root.
if [[ $EUID -eq 0 ]]; then
    "$0" --do-rebind "$dev"
elif [[ -x "$PRIV_PATH" ]]; then
    if ! sudo -n "$PRIV_PATH" --do-rebind "$dev" 2>/dev/null; then
        notify -u critical "Mouse reset failed" \
            "sudo refused. Run: ~/dotfiles/install.sh --install-mouse-fix"
        exit 1
    fi
else
    notify -u critical "Mouse reset not set up" \
        "Run: ~/dotfiles/install.sh --install-mouse-fix"
    exit 1
fi

sleep 1

# Confirm a driver actually attached this time.
bound=0
for i in /sys/bus/usb/devices/"$dev"/"$dev":*/; do
    [[ -e "$i/driver" ]] && bound=1
done

if [[ $bound -eq 1 ]]; then
    notify "Mouse reset" "$NAME rebound on $dev"
else
    notify -u critical "Mouse reset incomplete" \
        "$NAME re-enumerated on $dev but no driver attached. Replug it."
    exit 1
fi
