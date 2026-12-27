#!/bin/sh
set -eu
export PATH="$HOME/.local/bin:$HOME/.local/share/mise/shims:$PATH"

BASE_URL="https://download.eclipse.org/jdtls/milestones"
DATA_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/jdtls"
VERSION_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/jdtls/version"

die() {
	printf 'jdtls: %s\n' "$*" >&2
	exit 1
}

sha256_file() {
	if command -v sha256sum >/dev/null 2>&1; then
		sha256sum "$1" | awk '{print $1}'
	else
		shasum -a 256 "$1" | awk '{print $1}'
	fi
}

latest_version() {
	curl -fsSL --retry 3 "$BASE_URL/" |
		grep -oE '/jdtls/milestones/[0-9]+\.[0-9]+\.[0-9]+' |
		sed 's#.*/##' |
		sort -t. -k1,1n -k2,2n -k3,3n |
		tail -n1
}

current_version() {
	if [ -f "$VERSION_FILE" ]; then
		tr -d '[:space:]' <"$VERSION_FILE"
	fi
}

install_version() {
	version="$1"
	[ -n "$version" ] || die "version manquante"
	target="$DATA_ROOT/$version"
	if [ ! -d "$target/plugins" ]; then
		page="$(curl -fsSL --retry 3 "$BASE_URL/$version/")" || die "version introuvable : $version"
		archive="$(printf '%s\n' "$page" | grep -oE 'jdt-language-server-[^"<> ]+\.tar\.gz' | sort -u | head -n1)"
		[ -n "$archive" ] || die "archive introuvable pour $version"
		tmp="$(mktemp -d "${TMPDIR:-/tmp}/jdtls.XXXXXX")"
		trap 'rm -rf "$tmp"' 0 1 2 15
		curl -fsSL --retry 3 -o "$tmp/$archive" "$BASE_URL/$version/$archive" || die "téléchargement impossible"
		expected="$(curl -fsSL --retry 3 "$BASE_URL/$version/$archive.sha256" | awk 'NR==1 {print $1}')" || die "checksum introuvable"
		actual="$(sha256_file "$tmp/$archive")"
		[ -n "$expected" ] && [ "$actual" = "$expected" ] || die "checksum invalide pour $version"
		mkdir -p "$tmp/extract"
		tar -xzf "$tmp/$archive" -C "$tmp/extract" || die "extraction impossible"
		[ -d "$tmp/extract/plugins" ] || die "archive inattendue pour $version"
		mkdir -p "$DATA_ROOT"
		rm -rf "$target"
		mv "$tmp/extract" "$target"
		rm -rf "$tmp"
		trap - 0 1 2 15
	fi
	ln -sfn "$version" "$DATA_ROOT/current"
	mkdir -p "$(dirname "$VERSION_FILE")"
	tmp_version="$VERSION_FILE.tmp.$$"
	printf '%s\n' "$version" >"$tmp_version"
	mv "$tmp_version" "$VERSION_FILE"
	echo "jdtls $version installé"
}

cmd="${1:-install}"
case "$cmd" in
latest)
	latest="$(latest_version)"
	[ -n "$latest" ] || die "impossible de lire la dernière version Eclipse"
	printf '%s\n' "$latest"
	;;
current)
	current_version
	printf '\n'
	;;
install)
	version="${2:-}"
	if [ -z "$version" ]; then
		version="$(current_version)"
	fi
	if [ "$version" = "latest" ]; then
		version="$(latest_version)"
		[ -n "$version" ] || die "impossible de lire la dernière version Eclipse"
	fi
	install_version "$version"
	;;
*)
	die "usage : jdtls.sh [latest | current | install [version | latest]]"
	;;
esac
