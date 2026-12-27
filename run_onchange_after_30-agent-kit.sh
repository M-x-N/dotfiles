#!/bin/sh
set -eu
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
if [ -d "$CONFIG_HOME/agent-kit/source" ] && command -v agent-kit >/dev/null 2>&1; then
	agent-kit update --yes
fi
