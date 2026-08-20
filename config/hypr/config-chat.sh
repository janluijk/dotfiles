#!/bin/bash
# Open Claude Code on the dotfiles/config conversation.
#
# The session is stored per-project, keyed on the working directory, so the
# cd matters: this id only resolves from ~/dotfiles/config/hypr.
# Swap --resume for --continue if you'd rather pick up whatever the most
# recent conversation in this directory was.
PROJECT_DIR="$HOME/dotfiles/config/hypr"
SESSION_ID="67aafa58-63f3-4ebf-a296-a5e6cf26ae8f"

cd "$PROJECT_DIR" || exit 1
exec kitty --directory "$PROJECT_DIR" \
    fish -c "claude --resume $SESSION_ID; or claude"
