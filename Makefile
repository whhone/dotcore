EMACS ?= emacs
BASH ?= bash
TMUX_BIN ?= tmux
# Skip file-local variables (e.g. `eval: (org-auto-tangle-mode)`) in batch mode
# where user packages are not loaded, and strip trailing whitespace after tangling.
TANGLE_INIT := (progn (setq enable-local-variables nil) (add-hook 'org-babel-post-tangle-hook (lambda () (delete-trailing-whitespace) (save-buffer))))

.PHONY: tangle check

tangle:
	$(EMACS) --batch -l org --eval "$(TANGLE_INIT)" --eval '(org-babel-tangle-file "emacs/emacs.org")'
	$(EMACS) --batch -l org --eval "$(TANGLE_INIT)" --eval '(org-babel-tangle-file "bash/bash.org")'
	$(EMACS) --batch -l org --eval "$(TANGLE_INIT)" --eval '(org-babel-tangle-file "tmux/tmux.org")'
	$(EMACS) --batch -l org --eval "$(TANGLE_INIT)" --eval '(org-babel-tangle-file "nix-darwin/nix.org")'

check:
	@set -eu; \
	tmpdir="$$(mktemp -d)"; \
	trap 'rm -rf "$$tmpdir"' EXIT; \
	check_tangle() { \
		src="$$1"; shift; \
		sub="$$tmpdir/$$(dirname "$$src")"; \
		mkdir -p "$$sub"; \
		cp "$$src" "$$sub/$$(basename "$$src")"; \
		$(EMACS) --batch -l org --eval "$(TANGLE_INIT)" --eval "(org-babel-tangle-file \"$$sub/$$(basename "$$src")\")" >/dev/null; \
		for out in "$$@"; do \
			diff -u "$$out" "$$tmpdir/$$out" || { echo "Tangle drift detected in $$out (run 'make tangle')" >&2; exit 1; }; \
		done; \
	}; \
	check_tangle emacs/emacs.org emacs/emacs.el; \
	check_tangle bash/bash.org bash/bashrc; \
	check_tangle tmux/tmux.org tmux/tmux.conf; \
	check_tangle nix-darwin/nix.org nix-darwin/configuration.nix nix-darwin/home.nix; \
	$(BASH) -n bash/bashrc; \
	$(BASH) -n agents/agy/statusline.sh; \
	$(TMUX_BIN) -S "$$tmpdir/tmux.sock" -f tmux/tmux.conf start-server \; kill-server; \
	$(EMACS) --batch --eval '(with-temp-buffer (insert-file-contents "emacs/emacs.el") (emacs-lisp-mode) (check-parens))'; \
	$(EMACS) --batch --eval '(with-temp-buffer (insert-file-contents "emacs/user-lisp/magit-diff-wrap/magit-diff-wrap.el") (emacs-lisp-mode) (check-parens))'; \
	$(EMACS) --batch --eval '(with-temp-buffer (insert-file-contents "emacs/user-lisp/magit-diff-wrap/test/magit-diff-wrap-test.el") (emacs-lisp-mode) (check-parens))'; \
	$(MAKE) -C emacs/user-lisp/magit-diff-wrap lint; \
	$(MAKE) -C emacs/user-lisp/magit-diff-wrap test; \
	if command -v nix-instantiate >/dev/null 2>&1; then \
		nix-instantiate --parse nix-darwin/configuration.nix >/dev/null; \
		nix-instantiate --parse nix-darwin/home.nix >/dev/null; \
	fi; \
	echo "All checks passed."
