# Sourced at the end of ~/.config/fish/config.fish (Caelestia's).
# Personal fish config belongs here: ~/.config/fish is Caelestia-managed and
# is no longer symlinked into dotfiles, so edits there get overwritten.

# No greeting. Caelestia's fish_greeting runs an ASCII banner plus fastfetch
# on every new window, which is the bulk of the perceived terminal startup
# lag (~60ms warm, ~115ms cold, every single time).
#
# `set fish_greeting` alone is not enough: that only silences fish's *default*
# greeting function, and Caelestia ships its own
# ~/.config/fish/functions/fish_greeting.fish which ignores the variable.
# Redefining the function here shadows the autoloaded one.
set fish_greeting
function fish_greeting; end

# Ctrl+Backspace deletes a word. Bound under both names because which one
# fires depends on whether kitty's extended keyboard protocol is in play.
bind ctrl-backspace backward-kill-word
bind ctrl-h backward-kill-word

# Editor
alias vim=nvim

# Navigation
alias dotfiles='cd ~/dotfiles'
alias config='cd ~/dotfiles/config'
# Where personal hypr config actually lives (hypr-user.lua, hypr-vars.lua).
alias hypr='cd ~/dotfiles/config/caelestia'
# Caelestia's own hypr tree: upstream, untracked, reference only -- editing
# anything in here is overwritten by the next `caelestia update`.
alias hyprbase='cd ~/.config/hypr'
alias oo='cd ~/personal/vault/personal'

# Edit this file (where the aliases actually live now)
alias aliaschanger='nvim ~/dotfiles/config/caelestia/user-config.fish'

alias vimrc='cd ~/dotfiles/config/nvim; nvim'
alias nvimfzf='nvim (fzf)'

# Go. The authoritative setting is `go env -w GOPATH=...` in ~/.config/go/env
# (applied by install.sh), because an export here only reaches interactive fish
# -- scripts, bash and gopls would otherwise fall back to the default ~/go and
# recreate it. This just mirrors it so $GOPATH is visible in the shell.
set -gx GOPATH $HOME/.local/share/go
fish_add_path $GOPATH/bin
