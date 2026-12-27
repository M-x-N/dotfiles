#!/usr/bin/env python3
"""Read-only status, update preview and health checks for dotfiles."""
import argparse
import shutil
import sys

from common import (
    ENV,
    NVIM_CHECK,
    chezmoi_drift,
    git_dirty,
    jdtls_configured,
    jdtls_installed,
    jdtls_latest,
    lsp_missing,
    print_repo_state,
    run,
)


def cmd_status() -> int:
    print_repo_state()
    print("\n==> jdtls")
    print(f"configuré : {jdtls_configured() or 'absent'}")
    print(f"installé  : {jdtls_installed() or 'absent'}")
    return 0


def cmd_check() -> int:
    if git_dirty() or chezmoi_drift():
        print("! état non propre : `just update` refusera de démarrer")
    print("==> Mises à jour disponibles dans les plages configurées")
    run(["mise", "outdated", "--global"], check=False)
    print("\n==> Versions majeures disponibles")
    run(["mise", "outdated", "--global", "--bump"], check=False)
    print("\n==> jdtls")
    current = jdtls_configured() or "absent"
    latest = jdtls_latest()
    if latest is None:
        print("vérification Eclipse impossible")
    elif latest == current:
        print(f"à jour ({latest})")
    else:
        print(f"{current} -> {latest}")
    print("\nPlugins Neovim et parsers treesitter : mis à jour et validés par `just update`.")
    return 0


def cmd_doctor() -> int:
    print_repo_state()
    print("\n==> Binaires LSP et formateurs")
    missing = lsp_missing()
    print("\n==> Neovim")
    nvim = run(["nvim", "--headless", "-c", NVIM_CHECK, "-c", "qa"], check=False)
    if nvim.returncode != 0:
        print("nvim: échec du démarrage")
    print("\n==> agent-kit")
    if shutil.which("agent-kit", path=ENV["PATH"]):
        run(["agent-kit", "doctor"], check=False)
    else:
        print("agent-kit absent")
    if missing or nvim.returncode != 0:
        print("\n! problèmes détectés")
        return 1
    print("\nTout est opérationnel.")
    return 0


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["status", "check", "doctor"])
    args = parser.parse_args()
    if args.command == "status":
        return cmd_status()
    if args.command == "check":
        return cmd_check()
    return cmd_doctor()


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except RuntimeError as exc:
        print(f"erreur : {exc}", file=sys.stderr)
        raise SystemExit(1)
