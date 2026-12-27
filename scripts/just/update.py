#!/usr/bin/env python3
"""Update dotfiles-managed tools, validate them and create scoped commits."""
import argparse
import shutil
import sys
from pathlib import Path

from common import (
    CONFIG_HOME,
    ENV,
    JDTLS_VERSION,
    NVIM_CHECK,
    SOURCE,
    chezmoi_drift,
    git,
    git_dirty,
    jdtls_configured,
    jdtls_installed,
    jdtls_latest,
    run,
)

GROUPS = [
    (
        "mise",
        ["dot_config/mise/config.toml", "dot_config/mise/mise.lock"],
        "🌱 feat(mise): update development tools",
    ),
    (
        "jdtls",
        ["dot_config/jdtls/version"],
        "📦 feat(jdtls): update eclipse language server",
    ),
    (
        "nvim",
        ["dot_config/nvim/lazy-lock.json"],
        "🔒 feat(nvim): update plugin lockfile",
    ),
]


def ensure_clean() -> None:
    dirty = git_dirty()
    if dirty:
        raise RuntimeError("dépôt dotfiles non propre : committe ou stash d'abord\n" + dirty)
    drift = chezmoi_drift()
    if drift:
        raise RuntimeError("chezmoi status non vide : applique ou nettoie d'abord\n" + drift)


def sync_targets(*targets: Path) -> None:
    existing = [str(target) for target in targets if target.exists()]
    if existing:
        run(["chezmoi", "re-add", *existing])


def update_mise(major: bool) -> None:
    print("==> Mise à jour des outils mise")
    command = ["mise", "upgrade", "--global"]
    if major:
        command.append("--bump")
    run(command)
    sync_targets(CONFIG_HOME / "mise/config.toml", CONFIG_HOME / "mise/mise.lock")


def update_jdtls() -> None:
    print("==> Vérification de jdtls")
    latest = jdtls_latest()
    if latest is None:
        raise RuntimeError("impossible de déterminer la dernière version de jdtls")
    if latest != jdtls_configured() or latest != jdtls_installed():
        run(["sh", str(SOURCE / "scripts/jdtls.sh"), "install", latest])
        sync_targets(JDTLS_VERSION)


def update_nvim() -> None:
    print("==> Mise à jour des plugins Neovim")
    run(["nvim", "--headless", "+Lazy! update", "+qa"])
    sync_targets(CONFIG_HOME / "nvim/lazy-lock.json")
    print("==> Mise à jour des parsers treesitter")
    run(
        [
            "nvim",
            "--headless",
            "-c",
            "lua require('nvim-treesitter').update():wait(300000)",
            "-c",
            "qa",
        ]
    )


def update_agent_kit() -> None:
    if not (CONFIG_HOME / "agent-kit/source").is_dir():
        return
    if not shutil.which("agent-kit", path=ENV["PATH"]):
        return
    print("==> Mise à jour agent-kit")
    run(["agent-kit", "update", "--yes"])


def validate() -> None:
    print("==> Validation")
    from common import LSP_BINARIES

    missing = [binary for binary in LSP_BINARIES if not shutil.which(binary, path=ENV["PATH"])]
    if missing:
        raise RuntimeError("binaires LSP manquants : " + ", ".join(missing))
    result = run(["nvim", "--headless", "-c", NVIM_CHECK, "-c", "qa"], check=False)
    if result.returncode != 0:
        raise RuntimeError("validation Neovim en échec")
    drift = chezmoi_drift()
    if drift:
        raise RuntimeError("chezmoi status non vide après synchronisation\n" + drift)


def changed_lines(paths: list[Path]) -> int:
    total = 0
    out = git("diff", "--cached", "--numstat", "--", *[str(p) for p in paths]).stdout
    for line in out.splitlines():
        fields = line.split("\t")
        if len(fields) < 3 or not fields[0].isdigit():
            continue
        if fields[2].endswith(".lock") or Path(fields[2]).name == "package-lock.json":
            continue
        total += int(fields[0]) + int(fields[1])
    return total


def commit_groups() -> int:
    print("==> Commits")
    committed = 0
    for name, rel_paths, message in GROUPS:
        paths = [SOURCE / rel for rel in rel_paths]
        changed = [
            rel
            for rel, path in zip(rel_paths, paths)
            if path.exists() and git("status", "--porcelain", "--", rel).stdout.strip()
        ]
        if not changed:
            continue
        git("add", "--", *changed)
        if changed_lines(paths) > 300:
            raise RuntimeError(f"commit {name} trop gros (> 300 lignes hors lockfiles)")
        git("commit", "-m", message)
        print(f"  {message}")
        committed += 1
    if committed == 0:
        print("  Rien à mettre à jour, aucun commit créé.")
    return committed


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("command", choices=["update"])
    parser.add_argument("--major", action="store_true")
    args = parser.parse_args()
    try:
        ensure_clean()
        update_mise(args.major)
        update_jdtls()
        update_nvim()
        update_agent_kit()
        validate()
        commit_groups()
        return 0
    except RuntimeError as exc:
        print(f"erreur : {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
