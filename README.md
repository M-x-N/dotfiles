# dotfiles

macOS and Arch Linux config, managed with

- [chezmoi](https://www.chezmoi.io/) + [mise](https://mise.jdx.dev/).

## Contents

- `dot_config/nvim`: Neovim (lazy.nvim, LSP, themes, oil, review)
- `dot_config/ghostty`: terminal
- `dot_config/herdr`: workspace
- `dot_config/zsh`: shell
- `dot_gitconfig.tmpl`: git
- `dot_config/mise`: runtimes, LSP servers and formatters
- `dot_config/jdtls`, `dot_local/bin/jdtls`: Eclipse JDT (lsp)
- `dot_config/agent-kit`: agent rules and skills
- `dot_local/bin/theme`: Ghostty, Herdr, Neovim and Cra theme switcher
- `justfile`: maintenance commands
- `packages/`: Homebrew, Arch and AUR packages

## Setup

Install system packages:

```sh
# macOS
brew bundle --file packages/Brewfile

# Arch / Omarchy
sudo pacman -S --needed - < packages/arch/packages.txt
paru -S --needed - < packages/arch/aur.txt
```

Install the source and configure machine values:

```sh
chezmoi init https://github.com/M-x-N/dotfiles.git
cp ~/.local/share/chezmoi/scripts/chezmoi.toml.example ~/.config/chezmoi/chezmoi.toml
# edit ~/.config/chezmoi/chezmoi.toml
chezmoi apply
~/.local/share/chezmoi/scripts/bootstrap.sh
```

`bootstrap.sh` installs mise tools, jdtls, lazy.nvim plugins and agent-kit.
On a new machine without agent-kit config, run `agent-kit setup` once.

## Maintenance

The root `justfile` is installed as `~/justfile`.

| Command                | Action                                                     |
| ---------------------- | ---------------------------------------------------------- |
| `just status`          | Show repo, chezmoi drift and jdtls status                  |
| `just check`           | Preview available updates                                  |
| `just doctor`          | Check LSP binaries, Neovim and agent-kit                   |
| `just apply`           | Apply chezmoi and install jdtls                            |
| `just update`          | Update mise, jdtls, Neovim and agent-kit, validate, commit |
| `just update-major`    | Same as update, with major version bumps                   |
| `just update-packages` | Update Homebrew or paru/pacman packages                    |

`just update` requires a clean repo and `chezmoi status`, and does not push.

## Notes

- Machine-specific values (Git identity, memory path) live in
  `~/.config/chezmoi/chezmoi.toml` under `[data]`.
- Local extensions: `~/.config/zsh/local.zsh` is sourced and
  `~/.config/git/local.gitconfig` is included when present.
- Secrets live in `~/.secrets` and are sourced when present.
- `jdtls` is installed from Eclipse archives with SHA-256 verification under
  `~/.local/share/jdtls`; Java 25 comes from mise.
- Cra is macOS-only. On Linux, Cra commands are skipped.
- Herdr prefix: Hyper+space (`ctrl+alt+cmd+shift+space` on macOS,
  `ctrl+alt+super+shift+space` on Linux).
- Theme state is stored in `~/.config/theme/current` (default `solarized`).
- Change theme: `theme pick`, `theme set <name>` or `:Theme` in Neovim.
