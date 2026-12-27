# dotfiles

Personal dotfiles for macOS and Arch Linux (Omarchy), managed with
[chezmoi](https://www.chezmoi.io/) and [mise](https://mise.jdx.dev/).

## Layout

- `dot_config/nvim`: Neovim configuration managed by lazy.nvim
- `dot_config/ghostty`, `dot_config/herdr`: terminal workspace setup
- `dot_config/mise`: shared language runtimes, LSP servers and formatters
- `dot_config/agent-kit`: source of truth for coding-agent rules
- `dot_config/zsh`, `dot_zshrc.tmpl`, `dot_zprofile.tmpl`: shell setup
- `dot_gitconfig.tmpl`: Git configuration valid on macOS and Linux

Machine-specific values live in `~/.config/chezmoi/chezmoi.toml`, never in
this repository. Secrets stay in `~/.secrets` (not versioned).

## Install

1. Install chezmoi and the system packages from `packages/`.
2. Create `~/.config/chezmoi/chezmoi.toml` with the `[data]` values expected
   by the templates (see `scripts/README.md`).
3. Run `chezmoi apply` from this source directory.
4. Run `scripts/bootstrap.sh` once to install mise tools, lazy.nvim plugins
   and agent-kit files.
