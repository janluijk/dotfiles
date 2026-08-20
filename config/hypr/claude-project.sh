#!/usr/bin/env bash
#
# Open a kitty window running Claude Code on a project.
#
#   claude-project.sh <dir> [claude args...]
#
# Unless the caller passes --resume or --continue explicitly, this adds
# --continue when a previous conversation exists for that directory, and
# starts a fresh one when it does not. Claude keys its history on the working
# directory, so passing --continue for a project that has never been opened
# just errors -- hence the check rather than a blind flag.
#
# Bound in config/caelestia/hypr-user.lua:
#   SUPER+ALT+C     this dotfiles/config conversation
#   SUPER+SHIFT+G   the chess project

set -euo pipefail

DIR="${1:-}"
if [[ -z "$DIR" ]]; then
    echo "usage: $(basename "$0") <dir> [claude args...]" >&2
    exit 2
fi
shift

notify() { command -v notify-send >/dev/null && notify-send "$@" || echo "$*"; }

if [[ ! -d "$DIR" ]]; then
    notify -u critical "Claude Code" "Project directory not found: $DIR"
    exit 1
fi
DIR="$(cd "$DIR" && pwd)"   # normalise before deriving the history key

if ! command -v claude >/dev/null; then
    notify -u critical "Claude Code" "claude is not installed (see install.sh)"
    exit 1
fi

args=("$@")

# Add --continue only if the caller didn't already pick a mode.
has_mode=0
for a in "${args[@]}"; do
    case "$a" in --continue|-c|--resume) has_mode=1 ;; esac
done

if [[ $has_mode -eq 0 ]]; then
    # Claude stores per-project history under ~/.claude/projects, keyed on the
    # working directory with every "/" turned into "-".
    key="${DIR//\//-}"
    hist="${HOME}/.claude/projects/${key}"
    if compgen -G "$hist/*.jsonl" >/dev/null 2>&1; then
        args=(--continue "${args[@]}")
    fi
fi

exec kitty --directory "$DIR" -- claude "${args[@]}"
