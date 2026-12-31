# AGENTS.md

## Repository Overview

`dotcore` contains reusable, cross-platform configurations for Emacs, Bash, tmux, nix-darwin, and coding agents.
Emacs, Bash, tmux, and nix-darwin configurations are authored in `.org` files and tangled to their generated outputs via Org Babel:
- `emacs/emacs.org` -> `emacs/emacs.el`
- `bash/bash.org` -> `bash/bashrc`
- `tmux/tmux.org` -> `tmux/tmux.conf`
- `nix-darwin/nix.org` -> `nix-darwin/configuration.nix`, `nix-darwin/home.nix`

Shared coding-agent rules, skills, and helpers are stored as plain files under `agents/`:
- `agents/AGENTS.md`: shared cross-agent, cross-machine rules
- `agents/skills/<name>/SKILL.md`: shared skills (symlinked per agent)
- `agents/agy/statusline.sh`: Antigravity CLI status line script

## Conventions

### Literate Sources & Tangling
- Always edit the `.org` source file, never the tangled output directly.
- After editing outside Emacs, re-tangle with `make tangle` (or `emacs --batch -l org --eval '(org-babel-tangle-file "<path/to/file.org>")'`).
- Validate with `make check` (non-destructive tangle-drift check, `bash -n bash/bashrc`, `bash -n agents/agy/statusline.sh`, isolated `tmux` parse check, Emacs `check-parens`, and `nix-instantiate --parse` when Nix is available).

### Cross-Platform Compatibility (Guix / Debian / Rocky Linux / macOS)
- Target platforms are Guix, Debian, Rocky Linux, and macOS (with Homebrew Bash 5+).
- Guard GNU- or modern-ncurses-only features before enabling them unconditionally (for example, `tmux-direct` terminfo is absent on stock macOS; BSD `ls` lacks `--dired`).
- When adding or keeping a non-obvious flag, option, workaround, or platform guard, explain what it does and why directly in the `.org` prose or an inline comment (for example, tmux `-q` or `df -Ph`) so future edits stay clear.
