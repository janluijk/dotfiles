#!/usr/bin/env bash
#
# Packages this setup needs ON TOP OF what `caelestia install` pulls in.
#
# Caelestia already installs ~60 packages of its own (hyprland, fish, foot,
# starship, thunar, firefox, spotify, pipewire, fonts, zoxide, direnv, eza,
# lazygit, ripgrep, jq, cliphist, polkit, bluez, ...). Do NOT duplicate those
# here -- `caelestia install` owns them and tracks them in its own state file
# (~/.local/state/caelestia/dots-state.json). This file is only for the
# things our own config references that Caelestia does not provide.
#
# Run via ./install.sh, or standalone. Not run as root: yay refuses that and
# handles sudo itself.

set -euo pipefail

packages=(
  # --- Terminal + editor -------------------------------------------------
  kitty                 # our terminal (kbTerminal / SUPER+T); Caelestia ships foot
  neovim                # `vim` alias, config/nvim; Caelestia's nvim component is off
  fzf                   # the `nvimfzf` alias
  go                    # GOPATH is configured in install.sh's post_install

  # --- Hyprland session extras -----------------------------------------
  hypridle              # config/hypr/hypridle.conf (service is opt-in)
  hyprlock              # config/hypr/hyprlock.conf
  blueman               # blueman-applet, autostarted from hypr-user.lua
  keyd                  # capslock <-> esc remap; config in config/keyd/

  # --- Utilities our keybinds and scripts call --------------------------
  gpu-screen-recorder   # SUPER+SHIFT+N saves the replay buffer
  wtype                 # config/hypr/toggle-mouse-rebind.sh
  playerctl             # media keys / MPRIS

  # --- Apps that own a workspace (see hypr-user.lua APPS + rules) -------
  discord               # workspace 4  (Caelestia installs equibop; we use official)
  obsidian              # workspace 1
  steam                 # workspace 10 (Counter-Strike 2)
)

if [[ $EUID -eq 0 ]]; then
  echo "Do not run this as root -- yay handles sudo itself." >&2
  exit 1
fi

command -v yay >/dev/null || {
  echo "yay not found. Run ./install.sh, which bootstraps it." >&2
  exit 1
}

echo "Installing ${#packages[@]} extra packages (already-present ones are skipped)..."
yay -S --needed --noconfirm "${packages[@]}"
echo "Done."
