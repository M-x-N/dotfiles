#!/bin/sh
set -eu

export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"

LAZY_REF="${LAZY_REF:-v11.17.6}"
LAZY_REPO="https://github.com/folke/lazy.nvim.git"
LAZY_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/lazy/lazy.nvim"

if [ ! -d "$LAZY_DIR/.git" ]; then
	mkdir -p "$(dirname "$LAZY_DIR")"
	echo "Cloning lazy.nvim $LAZY_REF into $LAZY_DIR"
	git clone --filter=blob:none --branch "$LAZY_REF" "$LAZY_REPO" "$LAZY_DIR"
fi

if ! command -v nvim >/dev/null 2>&1; then
	echo "nvim introuvable dans le PATH" >&2
	exit 1
fi

echo "Syncing Neovim plugins"
nvim --headless "+Lazy! sync" +qa
