EMACS ?= emacs
BASH ?= bash
TMUX_BIN ?= tmux

.PHONY: tangle check

tangle:
	$(EMACS) --batch -l org --eval '(org-babel-tangle-file "emacs/emacs.org")'
	$(EMACS) --batch -l org --eval '(org-babel-tangle-file "bash/bash.org")'
	$(EMACS) --batch -l org --eval '(org-babel-tangle-file "tmux/tmux.org")'

check:
	@set -eu; \
	tmpdir="$$(mktemp -d)"; \
	trap 'rm -rf "$$tmpdir"' EXIT; \
	check_tangle() { \
		src="$$1"; out="$$2"; \
		sub="$$tmpdir/$$(dirname "$$src")"; \
		mkdir -p "$$sub"; \
		cp "$$src" "$$sub/$$(basename "$$src")"; \
		$(EMACS) --batch -l org --eval "(org-babel-tangle-file \"$$sub/$$(basename "$$src")\")" >/dev/null; \
		diff -u "$$out" "$$tmpdir/$$out" || { echo "Tangle drift detected in $$out (run 'make tangle')" >&2; exit 1; }; \
	}; \
	check_tangle emacs/emacs.org emacs/emacs.el; \
	check_tangle bash/bash.org bash/bashrc; \
	check_tangle tmux/tmux.org tmux/tmux.conf; \
	$(BASH) -n bash/bashrc; \
	$(BASH) -n agents/agy/statusline.sh; \
	$(TMUX_BIN) -S "$$tmpdir/tmux.sock" -f tmux/tmux.conf start-server \; kill-server; \
	$(EMACS) --batch --eval '(with-temp-buffer (insert-file-contents "emacs/emacs.el") (emacs-lisp-mode) (check-parens))'; \
	echo "All checks passed."
