# magit-diff-wrap

An Emacs minor mode that soft-wraps only diff hunk sections in `magit-status-mode` (and other Magit buffers), while keeping `truncate-lines` enabled for headers, file lists, and commit logs.

## Features

- Soft-wraps long diff lines at word boundaries inside `hunk` sections only
- Keeps non-diff sections (branch headers, file lists, commit logs, stashes) truncated on single lines
- Uses zero-width `before-string` overlays (does not modify buffer text, so hunk/region staging and unstaging continue to work)
- Automatically re-wraps on Magit buffer refreshes, hunk expansion, and window resizes
- Falls back to hard-wrapping for long spaceless tokens without breaking after the leading `+`/`-`/` ` diff marker

## Installation

```elisp
(use-package magit-diff-wrap
  :load-path "~/.core/emacs/user-lisp/magit-diff-wrap"
  :hook (magit-status-mode-hook . magit-diff-wrap-mode))
```

## Usage

Toggle the mode with `M-x magit-diff-wrap-mode`.

When enabled, `truncate-lines` is set locally so Magit's structural sections remain compact on single lines, while visible diff hunks wrap to fit the window width.

## Commands

- `magit-diff-wrap-mode` - Toggle soft-wrapping of diff hunk sections

## Customization

- `magit-diff-wrap-min-width` - Minimum wrap width in columns (default `20`)

## Development

```sh
make test   # run ERT tests
make lint   # run checkdoc on both .el files
```

## How It Works

Because Emacs's `truncate-lines` and `word-wrap` settings are strictly buffer-local, `visual-line-mode` cannot be enabled for only part of a buffer. This package works around that limitation:

1. Keeps `truncate-lines` enabled for the entire Magit buffer
2. Walks visible `magit-hunk-section` entries and inserts zero-width overlays with `before-string "\n"` at word boundaries up to `window-body-width`
3. Recomputes overlays on `magit-refresh-buffer-hook`, after `magit-section-show` (for lazily expanded hunks), and on buffer-local `window-size-change-functions`
4. Leaves actual buffer text untouched so Magit's diff operations remain unaffected
