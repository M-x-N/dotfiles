#!/bin/sh
set -eu
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE_DIR="$CONFIG_HOME/theme"
STATE_FILE="$STATE_DIR/current"
mkdir -p "$STATE_DIR"
if [ ! -s "$STATE_FILE" ]; then
	printf 'solarized\n' > "$STATE_FILE"
fi
THEME="$HOME/.local/bin/theme"
if [ -x "$THEME" ] && command -v nvim >/dev/null 2>&1; then
	current="$(tr -d '[:space:]' < "$STATE_FILE")"
	THEME_NO_RELOAD=1 "$THEME" apply "$current" >/dev/null 2>&1 || true
fi
