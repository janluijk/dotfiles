-- Overrides merged over ~/.config/hypr/variables.lua by hyprland.lua.
-- Only put values here that differ from the Caelestia defaults.

return {
    ----------------
    ---- APPS -----
    ----------------

    terminal     = "kitty",
    browser      = "firefox",
    fileExplorer = "thunar",

    --------------------
    ---- KEYBINDS ----
    --------------------

    -- The plain "launch here" binds are moved onto SUPER+ALT so that
    -- SUPER+T/B/E are free for the workspace toggles defined in
    -- hypr-user.lua. hl.bind() *stacks* rather than replaces, so the
    -- originals have to be relocated here rather than re-bound there.
    kbTerminal          = "SUPER + ALT + T",
    kbBrowser           = "SUPER + ALT + B",
    kbFileExplorer      = "SUPER + ALT + E",

    -- Move window to workspace goes back to CTRL+SUPER+<number>.
    -- Caelestia had that combo on "go to workspace group", so the two are
    -- swapped rather than just reassigned -- leaving both on CTRL+SUPER
    -- would stack the binds and fire both actions.
    kbMoveWinToWs       = "CTRL + SUPER",   -- was SUPER + ALT
    kbGoToWsGroup       = "SUPER + ALT",    -- was CTRL + SUPER
    kbGoToWs            = "SUPER",
    kbMoveWinToWsGroup  = "CTRL + SUPER + ALT",
}
