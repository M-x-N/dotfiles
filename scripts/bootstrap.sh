#!/bin/sh
set -eu

export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"

ROOT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
AGENT_KIT_SRC="${AGENT_KIT_REPO:-$HOME/Containers/MyApplications/agent-kit}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"

if ! command -v mise >/dev/null 2>&1; then
	echo "mise est requis : installe les paquets de packages/ d'abord" >&2
	exit 1
fi
echo "==> Installing mise tools"
mise install

echo "==> Installing jdtls"
sh "$ROOT/scripts/jdtls.sh" install

echo "==> Bootstrapping Neovim"
sh "$ROOT/scripts/bootstrap-nvim.sh"

echo "==> Checking agent-kit"
if ! command -v agent-kit >/dev/null 2>&1; then
	if [ -d "$AGENT_KIT_SRC" ]; then
		mkdir -p "$HOME/.local/bin"
		(cd "$AGENT_KIT_SRC" && go build -o "$HOME/.local/bin/agent-kit" ./cmd/agent-kit)
	elif command -v go >/dev/null 2>&1; then
		go install github.com/M-x-N/agent-kit/cmd/agent-kit@latest
	fi
fi

if command -v agent-kit >/dev/null 2>&1; then
	if [ -d "$CONFIG_HOME/agent-kit/source" ]; then
		agent-kit update --yes
	else
		echo "agent-kit config absent : lance 'agent-kit setup' une première fois"
	fi
else
	echo "agent-kit introuvable : installe-le puis lance 'agent-kit setup'" >&2
fi
