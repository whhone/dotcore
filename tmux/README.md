# Tmux

Reusable literate Tmux configuration.

See [tmux.org](tmux.org) for the full configuration and source of truth.

## Usage

Source `tmux.conf` from your `~/.config/tmux/tmux.conf` and add any local overrides afterward:

```conf
source-file ~/.core/tmux/tmux.conf

# Local tmux customizations...
```

Optional packages for CPU and temperature in the status bar: `sysstat` and `lm-sensors`.

Optional TPM plugins (`tmux-sensible`, `tmux-resurrect`, `tmux-continuum`, `tmux-cpu`):

```bash
git clone https://github.com/tmux-plugins/tpm ~/.config/tmux/plugins/tpm
```

Then press `prefix + I` inside tmux to install plugins. If you declare additional `@plugin` entries after `source-file`, call `run '~/.config/tmux/plugins/tpm/tpm'` again at the end of your local `tmux.conf`.
