# Dotfiles maintenance commands.
set shell := ["/bin/sh", "-cu"]

dotfiles := `chezmoi source-path`

# List available recipes
default:
    @just --list

# Show repository, chezmoi drift and jdtls status
status:
    @python3 -Bu "{{dotfiles}}/scripts/just/check.py" status

# Preview available updates without changing anything
check:
    @python3 -Bu "{{dotfiles}}/scripts/just/check.py" check

# Run health checks for tools, LSP binaries, Neovim and agent-kit
doctor:
    @python3 -Bu "{{dotfiles}}/scripts/just/check.py" doctor

# Apply chezmoi configuration and ensure jdtls is installed
apply:
    chezmoi apply
    @sh "{{dotfiles}}/scripts/jdtls.sh" install

# Update mise tools, jdtls, Neovim plugins and parsers, then auto-commit
update:
    @python3 -Bu "{{dotfiles}}/scripts/just/update.py" update

# Update major tool versions explicitly, then auto-commit
update-major:
    @python3 -Bu "{{dotfiles}}/scripts/just/update.py" update --major

# Update system packages with Homebrew or paru/pacman
update-packages:
    @sh "{{dotfiles}}/scripts/just/update-packages.sh"
