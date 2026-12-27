"""Shared paths, environment and helpers for dotfiles Just recipes."""
import os
import shutil
import subprocess
from pathlib import Path

SOURCE = Path(__file__).resolve().parents[2]
HOME = Path.home()
CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))
DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", HOME / ".local/share"))
JDTLS_VERSION = CONFIG_HOME / "jdtls" / "version"
JDTLS_LINK = DATA_HOME / "jdtls" / "current"

LSP_BINARIES = [
    "lua-language-server",
    "vtsls",
    "vscode-eslint-language-server",
    "vscode-css-language-server",
    "tailwindcss-language-server",
    "rust-analyzer",
    "jdtls",
    "copilot-language-server",
    "stylua",
    "prettier",
    "prettierd",
    "oxlint",
    "oxfmt",
    "tree-sitter",
    "shellcheck",
    "shfmt",
]

NVIM_CHECK = (
    "lua local ok = vim.fn.exists(':Lazy') == 2 and vim.g.colors_name ~= nil; "
    "if not ok then print('nvim: configuration invalide'); vim.cmd('cquit 1') end; "
    "print('nvim: démarrage ok')"
)

ENV = os.environ.copy()
ENV["PATH"] = ":".join(
    [str(HOME / ".local/bin"), str(DATA_HOME / "mise/shims"), ENV.get("PATH", "")]
)


def run(args: list[str], *, check: bool = True, capture: bool = False):
    result = subprocess.run(args, text=True, env=ENV, capture_output=capture)
    if check and result.returncode != 0:
        detail = (result.stderr or result.stdout or "").strip() if capture else ""
        message = f"échec : {' '.join(map(str, args))}"
        if detail:
            message += f" ({detail})"
        raise RuntimeError(message)
    return result


def git(*args: str):
    return run(["git", "-C", str(SOURCE), *args], capture=True)


def git_dirty() -> str:
    return git("status", "--porcelain").stdout.strip()


def chezmoi_drift() -> str:
    return run(["chezmoi", "status"], check=False, capture=True).stdout.strip()


def jdtls_configured() -> str:
    if not JDTLS_VERSION.is_file():
        return ""
    return JDTLS_VERSION.read_text(encoding="utf-8").strip()


def jdtls_latest() -> str | None:
    result = run(
        ["sh", str(SOURCE / "scripts/jdtls.sh"), "latest"], check=False, capture=True
    )
    if result.returncode != 0:
        return None
    return result.stdout.strip() or None


def jdtls_installed() -> str:
    if not JDTLS_LINK.exists():
        return ""
    return JDTLS_LINK.resolve().name


def print_repo_state() -> None:
    print("==> Dépôt dotfiles")
    print(git_dirty() or "propre")
    print("\n==> Drift chezmoi")
    print(chezmoi_drift() or "aucun")


def lsp_missing() -> list[str]:
    missing = []
    for binary in LSP_BINARIES:
        path = shutil.which(binary, path=ENV["PATH"])
        print(f"  {binary:32} {path or 'MANQUANT'}")
        if not path:
            missing.append(binary)
    return missing
