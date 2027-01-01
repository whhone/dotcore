# Emacs

Reusable literate Emacs configuration (requires Emacs 30+).

See [emacs.org](emacs.org) for the full configuration and source of truth. Bundled local packages live under `user-lisp/` (such as [magit-diff-wrap](user-lisp/magit-diff-wrap/README.md)) and are loaded automatically by `emacs.el`.

## Usage

Load `emacs.el` from your own `~/.emacs.d/init.el` with `load-file` and add any local customizations before or after it:

```emacs-lisp
;; -*- lexical-binding: t; -*-

(load-file "~/.core/emacs/emacs.el")

;; Your local customizations here, for example:
(setopt user-full-name "Your Name"
        user-mail-address "you@example.com")
```
