#!/bin/sh
set -eu

case "$(uname -s)" in
Darwin)
	if ! command -v brew >/dev/null 2>&1; then
		echo "Homebrew introuvable" >&2
		exit 1
	fi
	brew update
	brew upgrade
	;;
Linux)
	if command -v paru >/dev/null 2>&1; then
		paru -Syu
	elif command -v yay >/dev/null 2>&1; then
		yay -Syu
	elif command -v sudo >/dev/null 2>&1 && command -v pacman >/dev/null 2>&1; then
		sudo pacman -Syu
	else
		echo "gestionnaire de paquets Arch introuvable" >&2
		exit 1
	fi
	;;
*)
	echo "plateforme non supportée : $(uname -s)" >&2
	exit 1
	;;
esac
