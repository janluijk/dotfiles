# dotfiles

Arch Linux + Hyprland, built on top of [Caelestia](https://github.com/caelestia-dots).

## Bootstrap a new machine

```sh
git clone https://github.com/<you>/dotfiles ~/dotfiles
cd ~/dotfiles
./install.sh
```

Then log out and back into Hyprland.

```sh
./install.sh --links-only        # just refresh symlinks (fast, offline)
./install.sh --doctor            # health checks only
./install.sh --reinstall-shell   # re-run the Caelestia installer
```

## How this repo is layered — read this before editing

The desktop is **Caelestia**, installed from the AUR. `caelestia install`
deploys its own configs as **real files** into `~/.config` (hypr, fish, foot,
starship, btop, thunar, fastfetch, gtk/qt theming, …). It is the base layer and
this repo does not attempt to replace it.

Our config sits **on top**, through the extension points Caelestia provides:

**Looking for the Hyprland keybinds? `config/hypr/hypr-user.lua`.**

| File | What it does |
| --- | --- |
| `config/hypr/hypr-user.lua` | Arbitrary Hyprland Lua, loaded **last**. All personal binds, window rules and config overrides. **Start here.** |
| `config/hypr/hypr-vars.lua` | Overrides Caelestia's `variables.lua` (apps, keybind strings). |
| `config/caelestia/cli.json` | Caelestia CLI config (e.g. the Spotify launch-command fix). |
| `config/caelestia/user-config.fish` | Sourced at the end of Caelestia's `config.fish`. Aliases, key bindings. |
| `config/caelestia/shell.json` | Caelestia shell/bar settings. |

Caelestia loads the first two from `~/.config/caelestia/`, but they are kept in
`config/hypr/` and linked in individually, so that everything Hyprland-related
lives in the folder you would actually look in.

### The one rule

**Never add `hypr`, `fish` or `starship.toml` to `symlinks.yaml`.**

`caelestia install` *dereferences symlinks into real files* when it deploys.
Combined with dotbot's `relink: true`, listing those paths means one of two
things happens: dotbot deletes the live (untracked) Caelestia config, or
Caelestia replaces our symlink with a copy and the repo silently stops being
the source of truth. Both have already happened once.

`install.sh --doctor` checks for exactly this and will tell you if
`~/.config/hypr` ever becomes a symlink again.

For the same reason, `install.sh` runs **Caelestia first, dotbot second**.

## What's linked

Real symlinks into this repo (see `symlinks.yaml`):

```
~/.config/kitty            -> config/kitty
~/.config/nvim             -> config/nvim
~/.config/caelestia/hypr-user.lua     -> config/hypr/hypr-user.lua
~/.config/caelestia/hypr-vars.lua     -> config/hypr/hypr-vars.lua
~/.config/caelestia/cli.json          -> config/caelestia/cli.json
~/.config/caelestia/shell.json        -> config/caelestia/shell.json
~/.config/caelestia/user-config.fish  -> config/caelestia/user-config.fish
~/.config/caelestia/monitors          -> config/caelestia/monitors
~/.config/user-dirs.dirs   -> config/user-dirs.dirs
~/.config/hypr/hypridle.conf  -> config/hypr/hypridle.conf   # per-file:
~/.config/hypr/hyprlock.conf  -> config/hypr/hyprlock.conf   # parent is Caelestia's
```

## Packages

Two layers, deliberately kept separate:

- **Caelestia's ~60 packages** — installed by `caelestia install`, tracked in
  `~/.local/state/caelestia/dots-state.json`. The enabled component list is
  pinned in `install.sh` (`CAELESTIA_COMPONENTS`). Note `nvim` is intentionally
  **off** there, because we ship our own nvim config.
- **Ours** — `install-packages.sh`, only things Caelestia doesn't provide
  (kitty, neovim, hypridle/hyprlock, blueman, discord, obsidian, steam, …).
  Each entry has a comment saying which part of the config needs it.

## Keybinds (the personal ones)

Everything else is stock Caelestia. Defined in `config/hypr/hypr-user.lua`.

| Key | Action |
| --- | --- |
| `SUPER` + `T`/`B`/`D`/`E`/`M` | kitty / firefox / discord / thunar / spotify — go to its workspace, launching if needed |
| `SUPER+ALT` + `T`/`B`/`E` | launch on the *current* workspace instead |
| `SUPER` + 1-0 | go to workspace |
| `CTRL+SUPER` + 1-0 | move window to workspace |
| `SUPER+ALT` / `CTRL+SUPER+ALT` + 1-0 | same, for workspace *groups* |
| `SUPER+G` | chess GUI (the app itself) |
| `SUPER+ALT+C` | Claude Code on the dotfiles conversation |
| `SUPER+SHIFT+G` | Claude Code on the chess project, permission prompts off |
| `SUPER+ALT+G` | toggle gaming mode |
| `SUPER+ALT+M` | reset the mouse after a USB dropout |
| `SUPER+SHIFT+N` | save gpu-screen-recorder replay buffer |
| `SUPER+SHIFT+M` | exit Hyprland |

App→workspace map: 1 obsidian · 2 kitty · 3 firefox · 4 discord · 5 thunar ·
9 spotify · 10 Counter-Strike 2 (forced fullscreen, never resized).

### Two gotchas when adding binds

- `hl.bind()` **stacks**, it does not replace. Binding a key Caelestia already
  uses runs *both* actions. Use `hl.unbind("<keys>")` first, or relocate the
  original via `hypr-vars.lua` when it's variable-driven.
- Later `hl.window_rule()` calls win per-property, which is why our rules in
  `hypr-user.lua` override Caelestia's `special:` workspace assignments.

## keyd

`config/keyd/default.conf` holds the capslock <-> escape swap. It remaps at the
evdev layer, so it applies in the TTY and every app, and is unaffected by
Hyprland reloads. It lives in `/etc`, so `install.sh` installs it with sudo
rather than dotbot symlinking it. Apply edits with `sudo keyd reload`.

## Counter-Strike 2

CS2 gets workspace 10 and `immediate` (tearing) in `config/hypr/hypr-user.lua`,
and nothing else. In particular the rule does **not** force fullscreen or set
`suppress_event`: CS2 is an XWayland client that drives its own mode changes,
and making Hyprland refuse them meant every in-game resolution change ended
with CS2 segfaulting and Xwayland aborting, which kills all X11 windows and
looks like a compositor freeze.

**Do not change resolution from the in-game menu.** CS2 segfaults doing it
(`SEGV_MAPERR` in a worker thread, no `NVRM Xid`, so it is the game rather than
the GPU). With the rule above the session now survives that crash -- Xwayland
stays up and only the game dies -- but the crash itself is not ours to fix.

The game was found configured windowed at 1280x720 on a 2560x1440 display
(`setting.fullscreen 0`, `defaultres 1280`), and resizing a *windowed* XWayland
client is the path that crashes. Pin it instead, via Steam launch options:

```
-fullscreen -w 2560 -h 1440 -refresh 144
```

Better still, run it under gamescope, which nests the game in its own
compositor so a resolution change never reaches Hyprland at all:

```
gamescope -W 2560 -H 1440 -r 144 -f -- gamemoderun %command%
```

### Random ping spikes / kicked from servers

`NetworkManager` and `systemd-networkd` were both enabled and both taking a
DHCP lease on `eno1`, three seconds apart at boot:

```
21:12:09  NetworkManager:    new lease, address=192.168.20.61
21:12:12  systemd-networkd:  DHCPv4 address 192.168.20.62/24 acquired
```

That leaves the NIC with two addresses and two default routes at the same
metric, whose leases expire at different times. The outbound source address
can therefore change mid-session. A game server identifies a UDP session by
its source address and port, so when that flips the server sees an unknown
peer and drops you -- while TCP traffic (browser, Steam itself) just
reconnects and hides the problem entirely. That is why it looked CS2-specific.

Fix -- keep NetworkManager, which is what Caelestia installs and what the
shell's network widget talks to:

```sh
sudo systemctl disable --now systemd-networkd.socket systemd-networkd.service
sudo ip addr del 192.168.20.62/24 dev eno1   # drop the stale second address
```

`install.sh --doctor` checks for both this and for stray extra default routes.
systemd-networkd's leftover configs in `/etc/systemd/network/` are inert once
the service is off; `20-ethernet.network` matches `Name=en*` with `DHCP=yes`,
which is what grabbed the second lease.

### Mouse locks up / limited look angle

A separate bug from the crash above. Symptom: you can look around a small
angle, then the view smoothly slides back to where it started.

That is the pointer constraint dropping out. SDL flips between relative mouse
mode (free look) and absolute mode (pointer clamped to a region, view snaps
back to wherever the cursor really is). Two things make it likely here:

- Caelestia sets `SDL_VIDEODRIVER=wayland,x11,windows` globally
  (`~/.config/hypr/hyprland/env.lua`), so CS2 -- which loads SDL3 -- runs as a
  native Wayland client, and Source 2's Wayland pointer-lock path is the
  fragile one. Forcing X11 routes it through XWayland's well-tested grabs.
- The game is windowed at 1280x720, so the constraint region is that window
  rather than the screen.

Fix, simplest first:

```
SDL_VIDEODRIVER=x11 %command% -fullscreen -w 2560 -h 1440 -refresh 144
```

If it still drops out, let gamescope own the cursor -- `--force-grab-cursor`
means "always use relative mouse mode instead of flipping dependent on cursor
visibility", which is exactly this failure:

```
gamescope -W 2560 -H 1440 -r 144 -f --force-grab-cursor -- gamemoderun %command% -fullscreen
```

Those settings live in
`~/.local/share/Steam/userdata/<id>/730/local/cfg/cs2_video.txt` and in
`localconfig.vdf`; both are rewritten by Steam on exit, so edit them with Steam
closed, or just use the launch-options box in the UI.

Caelestia already tags the `gamescope` class opaque, immediate and
idle-inhibiting, so it inherits the same treatment.

## Testing something that can take the session down

Before triggering a suspected freeze, set up the way back in. In the CS2 case
Hyprland itself survived -- only Xwayland and its X11 windows died -- so most
recovery paths still work.

**Escape hatches, in order of preference**

1. `SUPER+SHIFT+K` -- panic kill (`config/hypr/panic-kill-game.sh`). Kills
   cs2/gamescope, letting Xwayland respawn. Works whenever Hyprland is alive,
   which was the case in the observed crash.
2. `Ctrl+Alt+F2` -- a TTY login (`NAutoVTs=6`, so tty2-6 spawn on demand).
   From there: `pkill -9 cs2`, or run the capture script below.
3. `Alt+SysRq + R E I S U B` -- clean emergency reboot. Requires
   `kernel.sysrq=1`, installed from `config/sysctl/99-sysrq.conf`; the Arch
   default of 16 is sync-only and will NOT reboot.
4. Hard power-off -- last resort, risks filesystem damage.

**Capture the evidence before rebooting**

```sh
~/dotfiles/config/hypr/crash-capture.sh
```

Hyprland's log lives in `/run` (tmpfs) and is destroyed by a reboot, which is
why the first CS2 freeze had to be reconstructed from the journal alone. This
copies it, plus this and the previous boot's journal, coredumps, NVRM Xid
errors and driver versions, into `~/crash-logs/<timestamp>/`. The journal is
already persistent (`/var/log/journal`), so `journalctl -b -1` survives.

**Protocol, least to most risky**

1. Run CS2 under gamescope first (launch options above). A crash then kills
   the nested compositor, not your Xwayland.
2. Watch from a second TTY: `journalctl -f | grep -iE 'cs2|Xwayland|NVRM'`.
3. Only then try it bare, and change resolution deliberately rather than
   waiting to stumble into it.
4. After any incident run the capture script *before* rebooting.

## Known issues

**quickshell breaks on every Qt update.** `quickshell-git` links Qt *private*
APIs, so a `qt6-base` point release breaks the `qs` binary:

```
qs: symbol lookup error: undefined symbol: _ZN23QUntypedProperty... Qt_6_PRIVATE_API
```

This takes down the Caelestia shell *and* the chess GUI at once, and looks like
a config problem. Fix: `yay -S quickshell-git`. `install.sh --doctor` detects it.

**Mouse dropouts.** The Glorious Model O (SINOWEALTH `258a:0036`) intermittently
falls off the USB bus, sometimes coming back with no driver bound to its HID
interfaces. `SUPER+ALT+M` rebinds it at the USB level. One-time setup:

```sh
./install.sh --install-mouse-fix
```

That installs a **root-owned** copy at `/usr/local/bin/reset-mouse` and grants
it `NOPASSWD`. The root-owned copy is the point: granting `NOPASSWD` to the
script in `~/dotfiles` would be passwordless root for anything, since you can
edit it. Re-run the flag after editing the script, as the installed copy is a
snapshot.

Scope: this rebinds the device but does **not** cut VBUS, so it cannot
cold-boot the mouse's microcontroller the way a physical replug does. It fixes
the "enumerated but no driver attached" case only. Recurring `error=-71`
(EPROTO) in `journalctl -k` is a physical-layer fault (cable or controller)
that no software can fix; on the Model O it is usually the cable's strain
relief. A software power-cycle is not an option either: the port hangs off the
xHCI root hub, and root-hub ports do not implement per-port power switching.

## Layout

```
config/
  hypr/         hypr-user.lua + hypr-vars.lua (the important files),
                plus scripts and hypridle/hyprlock configs
  caelestia/    Caelestia's own non-Hyprland config
  kitty/  nvim/ fully ours
install.sh            orchestrator: caelestia -> packages -> links -> doctor
install-packages.sh   our extra packages only
symlinks.yaml         dotbot link manifest
lib/dotbot            submodule
backup/               pre-Caelestia config, kept for reference (gitignored)
```
