# dotcore

My shared Emacs, tmux, bash, nix-darwin, and AI coding-agent configs loaded like a plugin, keeping machine-specific settings local.

## Why

I used to track `init.el`, `.bashrc`, and `tmux.conf` directly in git, which does not scale well across machines (for example, personal and work machines):

- **Single branch:** host-specific settings get mixed together, making it easier to accidentally expose confidential info.
- **One branch (or repo) per machine:** configs drift and get messy, with common settings duplicated across branches.

So I separated the common, general config into this repo. Each of my machines loads it like a plugin and keeps host-specific and private config local.

### Why Not Take Over `$HOME`?

Most dotfiles setups (GNU Stow, chezmoi, bare Git repos, Nix/Guix Home) take ownership of the entry-point files in `$HOME` and optionally pull in `.local` overrides. That works well for one-command bootstrapping across similar machines and covers tools without native `include`/`source` support.

`dotcore` inverts that: each machine owns its own entry-point files and explicitly loads this repo (`source`, `source-file`, `load-file`, or symlinks).

- **Why I prefer `dotcore`:**
  - **Flexible across OS setups and local control:** Works cleanly alongside declarative managers like Guix and Nix that already own dotfiles such as `~/.bashrc`, as well as pre-existing or corporate-managed configs. Each machine just adds a loader line instead of fighting over file ownership, and decides whether, when, and in what order to load each module.
  - **Clearer privacy boundary:** Public config stays strictly general. There is no need to leak host-specific checks like `if hostname == "..."` or `if secretpath exists` into a public repo.
- **Tradeoff I accept:**
  - **Local edits stay local:** Tweaks made in local files do not carry over to other machines unless moved into `dotcore`.

## Setup

1. Clone this repository to `~/.core`:

```bash
git clone https://github.com/whhone/dotcore.git ~/.core
```

2. Follow the setup guide for each module:
- [Emacs](emacs/README.md) (Emacs 30+)
- [Bash](bash/README.md)
- [Tmux](tmux/README.md)
- [nix-darwin](nix-darwin/README.md) (macOS)
- [Agents](agents/README.md) (shared rules and skills)

## Source & Tangling

`emacs/emacs.org`, `bash/bash.org`, `tmux/tmux.org`, and `nix-darwin/nix.org` tangle to `emacs/emacs.el`, `bash/bashrc`, `tmux/tmux.conf`, and `nix-darwin/{configuration,home}.nix` automatically on save with `org-auto-tangle-mode`. From the repository root, you can also tangle and validate with:

```bash
make tangle
make check
```
