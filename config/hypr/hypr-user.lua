-- ~/.config/caelestia/hypr-user.lua
--
-- Loaded LAST by ~/.config/hypr/hyprland.lua, after every Caelestia module.
-- This is the only place personal Hyprland config should live: the tree in
-- ~/.config/hypr is Caelestia-managed and untracked by git.
--
-- Two things to know before editing:
--   * hl.bind() STACKS, it does not replace. Binding a key Caelestia already
--     uses runs both actions. Use hl.unbind("<keys>") first, or relocate the
--     original via hypr-vars.lua when it is variable-driven.
--   * hl.config() and hl.window_rule() here override Caelestia, because this
--     file runs last and the last matching rule wins per property.

local home = os.getenv("HOME")
local dots = home .. "/dotfiles/config/hypr"

--------------------------------------------------------------------------
---- BEHAVIOUR OVERRIDES
--------------------------------------------------------------------------

-- Stop apps yanking the focus / dragging us to their workspace when they
-- start or update. Caelestia sets this true in hyprland/misc.lua.
hl.config({ misc = { focus_on_activate = false } })

-- Mouse. Caelestia's hyprland/input.lua configures the touchpad only, so
-- all four of these come across from the old config verbatim.
--
-- force_no_accel is the one that matters: it disables pointer acceleration
-- for a raw 1:1 signal, and in doing so it also bypasses `sensitivity`.
-- The old config set it in default-config.conf and never overrode it, so
-- the -0.875 below was inert there. Keeping the exact same combination
-- reproduces the old feel; dropping force_no_accel would suddenly make
-- -0.875 apply and the mouse crawl.
hl.config({
    input = {
        force_no_accel = true,
        sensitivity    = -0.875,
        accel_profile  = "flat",
        natural_scroll = false,
    },
})

-- Caelestia ships allow_tearing = false, which silently makes the
-- `immediate` rule on gamescope/steam_app_* in hyprland/rules.lua inert.
hl.config({ general = { allow_tearing = true } })

-- No automatic HDR switching for fullscreen windows. With the default
-- (cm_auto_hdr = 1) Hyprland flips the monitor into HDR/wide-gamut mode as
-- soon as a fullscreen surface (game, HDR video) advertises HDR. The
-- monitor runs at 8 bit -- the Samsung LC27G5xT on HDMI has no bandwidth for
-- 10 bit at 2560x1440@144 -- so fullscreen came out with wrong, washed-out
-- colours plus the "wide color gamut is enabled but the display is not in
-- 10-bit mode" notification. Fullscreen now stays in plain SDR/sRGB.
hl.config({ render = { cm_auto_hdr = 0 } })

-- Pin the monitor to plain 8-bit sRGB. Turning cm_auto_hdr off alone was not
-- enough: after an earlier HDR switch the HDMI connector's DRM "Colorspace"
-- property stayed on BT2020_RGB while Hyprland was rendering sRGB, so the
-- Samsung read sRGB pixels as BT.2020 and showed everything grey and washed
-- out (check with `modetest -M nvidia-drm -c`: Colorspace must be 0/Default).
-- supports_wide_color/supports_hdr = -1 stop Hyprland from ever signalling
-- wide gamut or HDR on this 8-bit link, and an explicit rule for the output
-- makes Hyprland apply the state again on reload.
hl.monitor({
    output              = "desc:Samsung Electric Company LC27G5xT HNAT304908",
    mode                = "2560x1440@144",
    position            = "0x0",
    scale               = 1,
    bitdepth            = 8,
    cm                  = "srgb",
    supports_wide_color = -1,
    supports_hdr        = -1,
})

--------------------------------------------------------------------------
---- ENVIRONMENT
--------------------------------------------------------------------------

-- nvidia
hl.env("LIBVA_DRIVER_NAME", "nvidia")
hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

-- Make Flatpak .desktop entries discoverable to launchers
hl.env("XDG_DATA_DIRS", "/var/lib/flatpak/exports/share:"
    .. home .. "/.local/share/flatpak/exports/share:/usr/local/share:/usr/share")

--------------------------------------------------------------------------
---- AUTOSTART
--------------------------------------------------------------------------

-- Caelestia's hyprland/execs.lua already handles the keyring, polkit,
-- cliphist, cursors, gammastep, mpris-proxy and the shell itself.
hl.on("hyprland.start", function()
    hl.exec_cmd("blueman-applet")
end)

--------------------------------------------------------------------------
---- APP WORKSPACES
--------------------------------------------------------------------------
-- Each app owns a plain numbered workspace. No special/scratchpad
-- workspaces: pressing the key focuses the workspace and launches the app
-- there if it isn't running yet, otherwise it just takes you to it.
--
-- The window rules further down pin each app to its workspace no matter
-- how it was started, and override the special: assignments Caelestia sets
-- in hyprland/rules.lua.

local APPS = {
    { key = "SUPER + T", ws = 2, class = "kitty",   cmd = "kitty"   },
    { key = "SUPER + B", ws = 3, class = "firefox", cmd = "firefox" },
    { key = "SUPER + D", ws = 4, class = "discord", cmd = "discord" },
    { key = "SUPER + E", ws = 5, class = "thunar",  cmd = "thunar"  },
    { key = "SUPER + M", ws = 9, class = "spotify", cmd = "spotify" },
}

-- Focus `ws`, and spawn `cmd` onto it if nothing matching `class` exists.
local function app_ws(ws, class, cmd)
    return function()
        hl.dispatch(hl.dsp.focus({ workspace = tostring(ws) }))

        for _, w in ipairs(hl.get_windows() or {}) do
            if w.class and string.find(w.class:lower(), class, 1, true) then
                return -- already running; the window rule keeps it on `ws`
            end
        end

        hl.dispatch(hl.dsp.exec_cmd(cmd, { workspace = tostring(ws) }))
    end
end

-- Caelestia binds SUPER+M and SUPER+D to its special-workspace toggles.
hl.unbind("SUPER + M")
hl.unbind("SUPER + D")

for _, a in ipairs(APPS) do
    hl.bind(a.key, app_ws(a.ws, a.class, a.cmd))
end

--------------------------------------------------------------------------
---- KEYBINDS
--------------------------------------------------------------------------

-- Exit Hyprland. Caelestia binds SUPER+SHIFT+M to a *duplicate* mute
-- toggle; mute stays available on the dedicated XF86AudioMute key.
hl.unbind("SUPER + SHIFT + M")
hl.bind("SUPER + SHIFT + M", hl.dsp.exit())

-- Chess GUI (own project). Opens on the current workspace. The old bind
-- pointed at ~/programming/chess/gui, which no longer exists.
hl.bind("SUPER + G", hl.dsp.exec_cmd("qs -p " .. home .. "/documents/programming/chess/gui"))

-- Claude Code, per project. See config/hypr/claude-project.sh.
local claude_project = dots .. "/claude-project.sh"

-- This dotfiles/config conversation.
hl.bind("SUPER + ALT + C", hl.dsp.exec_cmd(
    claude_project .. " " .. home .. "/dotfiles/config/hypr" ..
    " --resume 67aafa58-63f3-4ebf-a296-a5e6cf26ae8f"))

-- The chess project (engine + gui), with permission prompts off.
hl.bind("SUPER + SHIFT + G", hl.dsp.exec_cmd(
    claude_project .. " " .. home .. "/documents/programming/chess" ..
    " --dangerously-skip-permissions"))

-- Scripts. These live in the dotfiles tree, not in the Caelestia-owned
-- ~/.config/hypr where the old config expected them.
hl.bind("SUPER + ALT + G", hl.dsp.exec_cmd(dots .. "/gaming-mode.sh"))
-- Recover the mouse after a USB dropout (see the script header; needs a
-- sudoers NOPASSWD entry to run without a prompt).
hl.bind("SUPER + ALT + M", hl.dsp.exec_cmd(dots .. "/reset-mouse.sh"))

-- Save the gpu-screen-recorder replay buffer (was SUPER+N, which is now
-- Caelestia's sidebar).
hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("pkill -SIGUSR1 -f gpu-screen-recorder"))

-- Panic button. If a game takes Xwayland down with it, Hyprland survives and
-- its binds still fire, so this recovers the session without a reboot.
hl.bind("SUPER + SHIFT + K", hl.dsp.exec_cmd(dots .. "/panic-kill-game.sh"))

--------------------------------------------------------------------------
---- WINDOW RULES
--------------------------------------------------------------------------

-- Pin apps to their own workspace. These come after Caelestia's rules.lua,
-- so they override its special:music / special:communication assignments.
hl.window_rule({ match = { class = "obsidian" },                 workspace = "1" })
hl.window_rule({ match = { class = "kitty" },                    workspace = "2" })
hl.window_rule({ match = { class = "firefox" },                  workspace = "3" })
hl.window_rule({ match = { class = "discord|equibop|vesktop" },  workspace = "4" })
hl.window_rule({ match = { class = "thunar" },                   workspace = "5" })
-- Spotify under XWayland reports class "Spotify"; the native Wayland build
-- reports no class at all, hence the initial_title fallback.
hl.window_rule({ match = { class = "Spotify" },                  workspace = "9" })
hl.window_rule({ match = { initial_title = "^(Spotify|Spotify Free)$" }, workspace = "9" })

-- Terminal transparency. Caelestia tags `foot` opaque in rules.lua but not
-- kitty, so kitty needs the explicit opacity.
hl.window_rule({ match = { class = "kitty" }, opacity = "0.8 0.8" })

-- Chess GUI floats
hl.window_rule({ match = { title = "Chess Board|Chess - Load Game" }, float = true })

-- Counter-Strike 2: its own workspace, with tearing for lower input latency.
--
-- Deliberately does NOT force fullscreen or suppress the client's
-- maximize/fullscreen events. CS2 is an XWayland client that manages its own
-- mode changes; making Hyprland refuse them meant that every in-game
-- resolution change left the game inconsistent -- it segfaulted and took
-- Xwayland down with it, killing every X11 window and freezing the session.
--
-- Enforce "always fullscreen" in CS2's own video settings instead, or run it
-- under gamescope (see README) which isolates it from the compositor entirely.
hl.window_rule({
    match        = { class = "cs2|steam_app_730" },
    workspace    = "10",
    immediate    = true,
    idle_inhibit = "always",
})
