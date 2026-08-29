#!/usr/bin/env bash
#
# Snapshot everything needed to diagnose a session freeze, into a location
# that SURVIVES A REBOOT.
#
# Hyprland's log lives in /run (tmpfs), so rebooting destroys it -- which is
# why the first CS2 freeze could only be reconstructed from the journal.
# Run this after an incident and BEFORE rebooting, from the session or from
# a TTY (Ctrl+Alt+F2).
#
#   ~/dotfiles/config/hypr/crash-capture.sh

set -uo pipefail

OUT="$HOME/crash-logs/$(date +%Y%m%d-%H%M%S)"
mkdir -p "$OUT"

# Hyprland's log: the bit that would otherwise be lost.
for l in "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/hyprland.log; do
    [[ -f "$l" ]] && cp "$l" "$OUT/hyprland-$(basename "$(dirname "$l")").log"
done

# Journal for this boot, plus the previous one in case we already rebooted.
journalctl -b   --no-pager > "$OUT/journal-thisboot.txt"  2>&1
journalctl -b -1 --no-pager > "$OUT/journal-prevboot.txt" 2>&1

# Crashes, GPU faults, driver state.
coredumpctl list --no-pager   > "$OUT/coredumps.txt"  2>&1
journalctl --no-pager | grep -i "NVRM.*Xid" > "$OUT/nvidia-xid.txt" 2>&1
nvidia-smi                    > "$OUT/nvidia-smi.txt" 2>&1
{ echo "module: $(awk '{print $8}' /proc/driver/nvidia/version 2>/dev/null)"
  pacman -Q nvidia-580xx-dkms nvidia-580xx-utils 2>&1
  echo "kernel: $(uname -r)"; } > "$OUT/driver-versions.txt" 2>&1

# Compositor state, if it is still alive.
if hyprctl version &>/dev/null; then
    hyprctl version      > "$OUT/hypr-version.txt"  2>&1
    hyprctl clients      > "$OUT/hypr-clients.txt"  2>&1
    hyprctl monitors     > "$OUT/hypr-monitors.txt" 2>&1
    hyprctl configerrors > "$OUT/hypr-configerrors.txt" 2>&1
else
    echo "hyprctl unreachable - compositor is down or wedged" > "$OUT/hypr-DOWN.txt"
fi

echo "Captured to: $OUT"
ls "$OUT"
