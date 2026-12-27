# Scripts

Repository-only helpers, ignored by chezmoi through `.chezmoiignore`.

- `bootstrap.sh`: installs mise tools, jdtls, lazy.nvim + plugins, and updates
  agent-kit. Run after `chezmoi apply` on a new machine.
- `bootstrap-nvim.sh`: pins lazy.nvim, syncs plugins and updates treesitter
  parsers. Called by `bootstrap.sh`.
- `jdtls.sh`: resolves and installs Eclipse JDT LS under
  `~/.local/share/jdtls/<version>` with a SHA-256 check.
- `just/`: helpers used by the root `justfile` (`just update`, `just doctor`,
  `just update-packages`, ...).

System packages are installed separately from `packages/`.
