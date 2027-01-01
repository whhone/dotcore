EMACS ?= emacs

.PHONY: test lint

test:
	$(EMACS) -Q --batch --eval "(package-initialize)" -L . -l test/magit-diff-wrap-test.el -f ert-run-tests-batch-and-exit

lint:
	$(EMACS) -Q --batch --eval "(checkdoc-file \"magit-diff-wrap.el\")"
	$(EMACS) -Q --batch --eval "(checkdoc-file \"test/magit-diff-wrap-test.el\")"
