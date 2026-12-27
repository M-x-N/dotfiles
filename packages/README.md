# Packages

System package manifests, separate from mise-managed language tools.

- macOS: `brew bundle --file packages/Brewfile`
- Arch Linux / Omarchy:
  - `sudo pacman -S --needed - < packages/arch/packages.txt`
  - `paru -S --needed - < packages/arch/aur.txt`

`chezmoi` and `mise` are included so a fresh machine can bootstrap the rest.
Runtimes, LSP servers and formatters are declared in `dot_config/mise/config.toml`.
