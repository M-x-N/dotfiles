# dotfiles

Personal dotfiles for macOS and Arch Linux (Omarchy), managed with
[chezmoi](https://www.chezmoi.io/) and [mise](https://mise.jdx.dev/).

## What is managed

- `dot_config/nvim`: Neovim 0.12+ configuration managed by lazy.nvim
  (themes, LSP, oil sidebar, interactive commit review, shared theme picker)
- `dot_config/ghostty`: portable Ghostty config and custom themes
- `dot_config/herdr`: portable Herdr workspace config (Hyper+space prefix)
- `dot_config/mise`: runtimes, LSP servers and formatters as version ranges,
  with exact versions and checksums locked in `mise.lock`
- `dot_config/jdtls`, `dot_local/bin/jdtls`: Eclipse JDT LS version and
  portable launcher installed under `~/.local/share/jdtls`
- `dot_config/zsh`, `dot_zshrc.tmpl`, `dot_zprofile.tmpl`: shell environment
- `dot_config/agent-kit`: source of truth for coding-agent rules and skills
- `dot_config/oh-my-posh`: prompt theme
- `dot_gitconfig.tmpl`: Git config valid on macOS and Linux
- `dot_local/bin/theme`: cross-app theme switcher (Ghostty, Herdr, Neovim, Cra)
- `justfile`: maintenance commands installed as `~/justfile`
- `packages/`: Homebrew, Arch and AUR package manifests

Not versioned: secrets (`~/.secrets`), runtime theme state
(`~/.config/theme/current`), generated agent files and tool caches.

## Privacy and machine-specific values

All personal paths and identities live outside this repository in
`~/.config/chezmoi/chezmoi.toml` under `[data]`. See
`scripts/chezmoi.toml.example` for the expected keys.

## Install

### 1. System packages

Install `chezmoi` first, then use the manifests:

- macOS: `brew bundle --file packages/Brewfile`
- Arch / Omarchy:
  - `sudo pacman -S --needed - < packages/arch/packages.txt`
  - `paru -S --needed - < packages/arch/aur.txt`

### 2. Chezmoi source

Clone the private repository to the default source directory
`~/.local/share/chezmoi`, then write `~/.config/chezmoi/chezmoi.toml` from
`scripts/chezmoi.toml.example`.

### 3. Apply

```sh
chezmoi diff
chezmoi apply
~/.local/share/chezmoi/scripts/bootstrap.sh
```

`bootstrap.sh` installs mise tools, jdtls, pins and installs lazy.nvim, runs
the initial plugin sync, builds/installs agent-kit when needed and runs
`agent-kit update --yes` when agent-kit sources exist.

On a brand-new machine without agent-kit configuration, run
`agent-kit setup` once, then `agent-kit doctor`.

## Maintenance with just

The root `justfile` is installed as `~/justfile`, so `just` works from any
directory under `$HOME`; a project's own `justfile` keeps priority.

- `just status`: repository, chezmoi drift and jdtls status.
- `just check`: previews available updates without changing anything.
- `just doctor`: verifies LSP/formatter binaries, Neovim startup and
  agent-kit.
- `just apply`: applies chezmoi and ensures jdtls is installed.
- `just update`: updates mise tools within their configured ranges, updates
  jdtls, lazy.nvim plugins and treesitter parsers, refreshes agent-kit, then
  validates Neovim and creates scoped Gitmoji commits (no push).
- `just update-major`: same workflow but also bumps major versions.
- `just update-packages`: updates system packages with Homebrew or paru/pacman.

`just update` refuses to start when the repository or `chezmoi status` is
not clean. It stages files explicitly, keeps commits under 300 changed lines
outside lockfiles, and leaves changes uncommitted for inspection if a
validation fails.

## Daily usage

- Change theme everywhere: `theme pick`, `theme set <name>` or `theme` in a
  shell; inside Neovim use `:Theme` or `<leader>th`.
- Re-apply the active theme to Cra spaces: `theme cra` (macOS only, Cra
  closed).
- Sync Cra shortcuts: `theme keys sync` (Cra closed) and `theme keys pull`.
- Check LSPs in Neovim: `:checkhealth vim.lsp` and `<leader>cl`.
- Update development tools: `just check`, then `just update`.
- Agent rules: edit `dot_config/agent-kit/`, commit, then `chezmoi apply`
  (the hook runs `agent-kit update --yes`).

## Platform notes

- **Theme state**: `~/.config/theme/current` is local runtime state, default
  `solarized`. Ghostty reads it through the generated
  `~/.config/ghostty/theme.conf` fragment; templates make `chezmoi apply`
  preserve the active theme.
- **jdtls**: installed by `scripts/jdtls.sh` from the official Eclipse
  milestone archive with a SHA-256 check; Java 25 comes from mise. It is no
  longer installed through Homebrew or AUR.
- **Cra** is macOS-only. Linux skips Cra palettes and keybinding commands
  without failing.
- **Herdr prefix**: Hyper+space on both platforms (`ctrl+alt+cmd+shift+space`
  on macOS, `ctrl+alt+super+shift+space` on Linux). Caps Lock -> Hyper
  remapping is not managed yet; macOS currently uses Vorsicht, Linux users
  press the chord directly until a shared remap is added.
- **Shell**: zsh is the default on both macOS and Omarchy; no login-shell
  change is made.
- **Secrets**: `~/.secrets` is sourced when present but never tracked.
