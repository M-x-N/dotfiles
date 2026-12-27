# Scripts

Repository-only helpers, ignored by chezmoi through `.chezmoiignore`.

- `bootstrap.sh`: installs mise tools, lazy.nvim + plugins, and updates
  agent-kit. Run after `chezmoi apply` on a new machine.
- `bootstrap-nvim.sh`: pins lazy.nvim and runs its plugin sync. Called by
  `bootstrap.sh`.

System packages are installed separately from `packages/`.
