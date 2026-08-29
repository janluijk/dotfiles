#!/usr/bin/env bash
#
# Bootstrap this machine from the dotfiles repo.
#
# Safe to re-run: every phase is idempotent and skips work already done.
#
#   ./install.sh                 full bootstrap
#   ./install.sh --links-only    just refresh the symlinks (fast, no network)
#   ./install.sh --reinstall-shell
#                                re-run the Caelestia installer even if it
#                                has already been applied
#   ./install.sh --doctor        only run the health checks
#   ./install.sh --install-mouse-fix
#                                install the root-owned mouse-reset helper
#                                and its sudoers rule (needs sudo)
#
# ORDER MATTERS. `caelestia install` deliberately *dereferences symlinks into
# real files* when it deploys its configs, so it has to run BEFORE dotbot.
# Running it afterwards would silently replace our symlinks with copies and
# the repo would stop being the source of truth -- which is exactly what
# happened to config/hypr, config/fish and starship.toml once already.

set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DOTBOT_DIR="lib/dotbot"
DOTBOT_BIN="bin/dotbot"
SYMLINK_FILE="symlinks.yaml"

# The Caelestia components enabled on this setup. Pinned so a new machine
# matches instead of taking whatever the upstream defaults happen to be.
#
# `nvim` is deliberately NOT in this list: we ship our own nvim config via
# dotbot, and enabling Caelestia's would fight that symlink.
CAELESTIA_COMPONENTS="hypr,fish,foot,fastfetch,btop,micro,thunar,starship,firefox,gtk,qt,auth,network,bluetooth,pipewire,clipboard,fonts,tools,spotify,vscodium,vscode,zed,discord,todoist,uwsm,zen"

CAELESTIA_STATE="${XDG_STATE_HOME:-$HOME/.local/state}/caelestia/dots-state.json"

DO_LINKS_ONLY=0
DO_REINSTALL_SHELL=0
DO_DOCTOR_ONLY=0
DO_MOUSE_FIX_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --links-only)      DO_LINKS_ONLY=1 ;;
    --reinstall-shell) DO_REINSTALL_SHELL=1 ;;
    --doctor)          DO_DOCTOR_ONLY=1 ;;
    --install-mouse-fix) DO_MOUSE_FIX_ONLY=1 ;;
    -h|--help)         sed -n '2,20p' "$0" | sed 's/^# \?//'; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

info() { printf '\n\033[1;34m==>\033[0m \033[1m%s\033[0m\n' "$*"; }
step() { printf '    \033[32m->\033[0m %s\n' "$*"; }
warn() { printf '    \033[33m!!\033[0m %s\n' "$*" >&2; }
die()  { printf '\n\033[1;31mxx\033[0m %s\n' "$*" >&2; exit 1; }

#-------------------------------------------------------------------------
preflight() {
  info "Preflight"

  [[ $EUID -ne 0 ]] || die "Do not run this as root. It uses sudo where needed."
  command -v pacman >/dev/null || die "This script targets Arch Linux (no pacman found)."

  export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
  export XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
  export XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
  export XDG_BIN_HOME="${XDG_BIN_HOME:-$HOME/.local/bin}"
  mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_STATE_HOME" "$XDG_BIN_HOME"
  step "XDG dirs ready"

  if ! pacman -Qq base-devel &>/dev/null && ! pacman -Qgq base-devel &>/dev/null; then
    step "Installing base-devel + git (needed to build AUR packages)"
    sudo pacman -S --needed --noconfirm base-devel git
  fi

  if ! command -v yay >/dev/null; then
    step "Installing yay (AUR helper)"
    tmp="$(mktemp -d)"
    git clone --depth 1 https://aur.archlinux.org/yay-bin.git "$tmp/yay-bin"
    (cd "$tmp/yay-bin" && makepkg -si --noconfirm)
    rm -rf "$tmp"
  fi
  step "yay present: $(yay --version | head -1)"
}

#-------------------------------------------------------------------------
install_caelestia() {
  info "Caelestia (base desktop + its own configs)"

  if [[ -f "$CAELESTIA_STATE" && $DO_REINSTALL_SHELL -eq 0 ]]; then
    step "Already applied, skipping (--reinstall-shell to force)"
    return
  fi

  # caelestia install *is* the installer, but it ships in caelestia-cli,
  # so that package has to exist before we can call it.
  step "Installing caelestia-cli + caelestia-shell"
  yay -S --needed --noconfirm caelestia-cli caelestia-shell

  step "Running the Caelestia installer (deploys hypr/fish/starship/... configs)"
  caelestia install --aur-helper yay --noconfirm \
    --enable-components "$CAELESTIA_COMPONENTS"
}

#-------------------------------------------------------------------------
install_packages() {
  info "Our extra packages"
  local script="$DOTFILES_DIR/install-packages.sh"
  [[ -x "$script" ]] || chmod +x "$script"
  "$script"
}

#-------------------------------------------------------------------------
install_claude() {
  info "Claude Code"
  if command -v claude >/dev/null; then
    step "Already installed: $(claude --version 2>/dev/null || echo present)"
    return
  fi
  # Not packaged; this is the official installer. Needed by
  # config/hypr/config-chat.sh (SUPER+ALT+C).
  step "Installing via the official installer"
  curl -fsSL https://claude.ai/install.sh | bash || warn "Claude Code install failed; install it manually."
}

#-------------------------------------------------------------------------
link_configs() {
  info "Symlinks (dotbot)"
  cd "$DOTFILES_DIR"
  git -C "$DOTBOT_DIR" submodule sync --quiet --recursive 2>/dev/null || true
  git submodule update --init --recursive "$DOTBOT_DIR"
  chmod +x "$DOTBOT_DIR/$DOTBOT_BIN"
  "$DOTFILES_DIR/$DOTBOT_DIR/$DOTBOT_BIN" -d "$DOTFILES_DIR" -c "$SYMLINK_FILE"
}

#-------------------------------------------------------------------------
post_install() {
  info "Post-install"

  if command -v xdg-user-dirs-update >/dev/null; then
    xdg-user-dirs-update && step "Refreshed XDG user dirs"
  fi

  # Full SysRq, so a wedged session can still be rebooted cleanly with
  # Alt+SysRq+REISUB instead of a hard power-off.
  if ! sudo cmp -s "$DOTFILES_DIR/config/sysctl/99-sysrq.conf" /etc/sysctl.d/99-sysrq.conf; then
    sudo install -o root -g root -m 0644 -D \
      "$DOTFILES_DIR/config/sysctl/99-sysrq.conf" /etc/sysctl.d/99-sysrq.conf
    sudo sysctl --system >/dev/null 2>&1
    step "SysRq enabled (kernel.sysrq=$(sysctl -n kernel.sysrq))"
  else
    step "SysRq already configured"
  fi

  # keyd remaps at the evdev layer (capslock <-> esc). Its config lives in
  # /etc, so it is not something dotbot can symlink -- install it here.
  if command -v keyd >/dev/null; then
    if ! sudo cmp -s "$DOTFILES_DIR/config/keyd/default.conf" /etc/keyd/default.conf; then
      sudo install -o root -g root -m 0644 -D \
        "$DOTFILES_DIR/config/keyd/default.conf" /etc/keyd/default.conf
      sudo systemctl enable --now keyd
      sudo keyd reload
      step "keyd config installed and reloaded"
    else
      step "keyd config already current"
    fi
  fi

  # starship's defaults are tight: command_timeout 500ms and scan_timeout 30ms.
  # Transient disk contention (a big pacman run, a cold page cache) makes a
  # perfectly healthy git call or directory scan exceed them, and the prompt
  # prints a [WARN] on terminal startup. Neither is a real problem -- git runs
  # in single-digit ms here and $HOME has ~60 entries -- so raise the ceilings.
  # Raising them costs nothing normally, since starship only waits when
  # something is actually slow.
  #
  # starship.toml is deployed by Caelestia and starship has no include
  # mechanism, so this is an idempotent patch rather than a fork: forking a
  # 300-line theme to change two keys means silently missing every upstream
  # theme fix. A `caelestia update` may revert it, hence re-applied each run.
  local starship_conf="$XDG_CONFIG_HOME/starship.toml"
  if [[ -f "$starship_conf" ]]; then
    local kv key val
    for kv in "command_timeout=1000" "scan_timeout=100"; do
      key="${kv%%=*}"; val="${kv#*=}"
      if grep -qE "^[[:space:]]*$key" "$starship_conf"; then
        step "starship $key already set"
      else
        # Inserted after line 1 so Caelestia's "# version:" marker stays first.
        awk -v k="$key" -v v="$val" 'NR==1{
               print
               print ""
               print "# Patched by dotfiles install.sh -- see post_install()."
               print k " = " v
               next
             }1' "$starship_conf" > "$starship_conf.tmp" \
          && mv "$starship_conf.tmp" "$starship_conf"
        step "starship $key -> $val"
      fi
    done
  fi

  # Keep Go out of ~/go. This has to go through `go env -w` (which writes
  # ~/.config/go/env) rather than a shell export: an exported GOPATH only
  # exists in shells that source our config, so anything else -- a script,
  # bash, gopls launched by nvim -- falls back to the default ~/go and
  # recreates it.
  if command -v go >/dev/null; then
    go env -w GOPATH="$XDG_DATA_HOME/go" GOBIN="$XDG_DATA_HOME/go/bin"
    step "GOPATH -> $XDG_DATA_HOME/go ($(go env GOPATH))"
  fi

  # hypridle is opt-in: Caelestia has its own idle/lock handling, and we only
  # ship the config. Enable it yourself with:
  #   systemctl --user enable --now hypridle
  if systemctl --user is-enabled hypridle &>/dev/null; then
    step "hypridle service is enabled"
  else
    step "hypridle not enabled (config is in place; enable it if you want it)"
  fi
}

#-------------------------------------------------------------------------
# The SUPER+ALT+M mouse reset needs root for its sysfs writes. Install a
# ROOT-OWNED copy and grant that copy NOPASSWD.
#
# The copy is deliberately not the one in ~/dotfiles: granting NOPASSWD to a
# script you can edit -- or that lives in a directory you can rename -- is
# equivalent to passwordless root for anything.
install_mouse_fix() {
  info "Mouse reset helper"

  local src="$DOTFILES_DIR/config/hypr/reset-mouse.sh"
  local dst="/usr/local/bin/reset-mouse"
  local sudoers="/etc/sudoers.d/reset-mouse"

  [[ -f "$src" ]] || die "missing $src"

  step "Installing root-owned copy at $dst"
  sudo install -o root -g root -m 0755 "$src" "$dst"

  step "Granting NOPASSWD for $dst"
  printf '%s ALL=(root) NOPASSWD: %s\n' "$USER" "$dst" \
    | sudo install -o root -g root -m 0440 /dev/stdin "$sudoers"

  # A malformed sudoers file can lock you out of sudo entirely, so validate
  # and roll back rather than leaving it in place.
  if sudo visudo -cqf "$sudoers"; then
    step "sudoers syntax OK"
  else
    sudo rm -f "$sudoers"
    die "sudoers validation failed; removed $sudoers"
  fi

  if sudo -n "$dst" --do-rebind nonexistent 2>/dev/null; then
    warn "unexpected: helper accepted a bogus device"
  else
    step "Passwordless invocation works (helper correctly rejected a bogus device)"
  fi

  info "Done. SUPER+ALT+M now works without a password prompt."
  warn "Re-run this after editing reset-mouse.sh -- the installed copy is a snapshot."
}

#-------------------------------------------------------------------------
doctor() {
  info "Health checks"
  local bad=0

  # ~/.config/hypr must be a REAL directory owned by Caelestia. If it is ever
  # a symlink into this repo, something re-added it to symlinks.yaml and the
  # live lua config is about to be destroyed.
  if [[ -L "$XDG_CONFIG_HOME/hypr" ]]; then
    warn "~/.config/hypr is a SYMLINK. It must be a real dir (Caelestia owns it)."
    warn "Remove the hypr entry from symlinks.yaml."
    bad=1
  elif [[ -f "$XDG_CONFIG_HOME/hypr/hyprland.lua" ]]; then
    step "~/.config/hypr: real dir with hyprland.lua (correct)"
  else
    warn "~/.config/hypr/hyprland.lua missing -- Caelestia not deployed?"
    bad=1
  fi

  # Our override hooks must be symlinks back into the repo.
  for f in caelestia/hypr-user.lua caelestia/hypr-vars.lua caelestia/cli.json \
           caelestia/user-config.fish kitty/kitty.conf nvim/init.lua; do
    if [[ -e "$XDG_CONFIG_HOME/$f" ]]; then
      step "present: ~/.config/$f"
    else
      warn "missing: ~/.config/$f"
      bad=1
    fi
  done

  # quickshell links Qt *private* APIs, so any qt6-base update breaks the
  # binary and takes down both the Caelestia shell and the chess GUI.
  if command -v qs >/dev/null; then
    if qs --version &>/dev/null; then
      step "quickshell OK: $(qs --version 2>&1 | head -1)"
    else
      warn "quickshell is broken (usually a qt6-base update). Fix:  yay -S quickshell-git"
      bad=1
    fi
  fi

  # Mouse reset helper.
  if [[ -x /usr/local/bin/reset-mouse ]]; then
    if [[ "$(stat -c %U /usr/local/bin/reset-mouse)" == "root" ]]; then
      step "mouse reset helper installed (root-owned)"
    else
      warn "/usr/local/bin/reset-mouse is NOT root-owned -- that is a root hole."
      bad=1
    fi
  else
    step "mouse reset helper not installed (./install.sh --install-mouse-fix)"
  fi

  # Two network managers on one NIC means two DHCP leases, two addresses and
  # two equal-metric default routes. The source address can then change
  # mid-session, which silently breaks long-lived UDP connections (games)
  # while TCP just reconnects and hides it.
  local nm_active=0 nd_active=0
  systemctl is-active NetworkManager   &>/dev/null && nm_active=1
  systemctl is-active systemd-networkd &>/dev/null && nd_active=1
  if [[ $nm_active -eq 1 && $nd_active -eq 1 ]]; then
    warn "NetworkManager AND systemd-networkd are both active -- pick one."
    warn "  sudo systemctl disable --now systemd-networkd.socket systemd-networkd.service"
    bad=1
  else
    step "single network manager active"
  fi

  local ndef
  ndef=$(ip route show default 2>/dev/null | wc -l)
  if [[ "$ndef" -gt 1 ]]; then
    warn "$ndef default routes present -- source address may flip mid-connection:"
    ip route show default | sed 's/^/      /' >&2
    bad=1
  fi

  # Hyprland config must parse.
  if command -v hyprctl >/dev/null && hyprctl version &>/dev/null; then
    local errs
    errs="$(hyprctl configerrors 2>/dev/null | tr -d '[:space:]')"
    if [[ -z "$errs" ]]; then
      step "hyprctl configerrors: clean"
    else
      warn "Hyprland config errors present -- run: hyprctl configerrors"
      bad=1
    fi
  fi

  if [[ $bad -eq 0 ]]; then
    info "All checks passed."
  else
    warn "Some checks failed (see above)."
  fi
}

#-------------------------------------------------------------------------
main() {
  if [[ $DO_DOCTOR_ONLY -eq 1 ]]; then
    preflight >/dev/null 2>&1 || true
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
    doctor
    return
  fi

  if [[ $DO_MOUSE_FIX_ONLY -eq 1 ]]; then
    install_mouse_fix
    return
  fi

  if [[ $DO_LINKS_ONLY -eq 1 ]]; then
    export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
    link_configs
    doctor
    return
  fi

  preflight
  install_caelestia   # must precede link_configs -- see header
  install_packages
  install_claude
  link_configs
  post_install
  install_mouse_fix
  doctor

  info "Done. Log out and back into Hyprland to pick everything up."
}

main
