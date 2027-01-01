;;; magit-diff-wrap-test.el --- Tests for magit-diff-wrap -*- lexical-binding: t; -*-

;;; Commentary:

;; ERT tests for `magit-diff-wrap'.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'magit-diff-wrap)

(defun magit-diff-wrap-test--overlay-positions ()
  "Return sorted start positions of `magit-diff-wrap' overlays in current buffer."
  (sort
   (mapcar #'overlay-start
           (cl-remove-if-not
            (lambda (ov) (overlay-get ov 'magit-diff-wrap))
            (overlays-in (point-min) (point-max))))
   #'<))

(ert-deftest magit-diff-wrap-test-short-line-no-overlays ()
  "Lines within the target width should not receive any wrap overlays."
  (with-temp-buffer
    (insert "+short diff line\n")
    (goto-char (point-min))
    (magit-diff-wrap--line (line-beginning-position) (line-end-position) 30)
    (should (null (magit-diff-wrap-test--overlay-positions)))))

(ert-deftest magit-diff-wrap-test-word-boundary-wrap ()
  "Long lines with spaces should wrap cleanly after whitespace."
  (with-temp-buffer
    (insert "+alpha beta gamma delta epsilon zeta\n")
    (goto-char (point-min))
    (magit-diff-wrap--line (line-beginning-position) (line-end-position) 14)
    (let ((positions (magit-diff-wrap-test--overlay-positions)))
      (should (= (length positions) 2))
      (dolist (pos positions)
        ;; Every wrap break should occur immediately after a space.
        (should (eq (char-before pos) ?\s))))))

(ert-deftest magit-diff-wrap-test-long-spaceless-token ()
  "Long spaceless tokens should hard-wrap without looping or breaking at col 1."
  (with-temp-buffer
    (insert "+abcdefghijklmnopqrstuvwxyz0123456789\n")
    (goto-char (point-min))
    (magit-diff-wrap--line (line-beginning-position) (line-end-position) 15)
    (let ((positions (magit-diff-wrap-test--overlay-positions)))
      (should (= (length positions) 2))
      ;; First break should be at column 15, not right after '+'.
      (should (> (car positions) (+ (point-min) 2))))))

(ert-deftest magit-diff-wrap-test-hunk-only-wrapping ()
  "Only visible hunk sections should be wrapped, and disabling cleans up."
  (with-temp-buffer
    (insert "Header line that is much longer than twenty characters\n")
    (let ((hunk-start (point)))
      (insert "@@ -1,1 +1,1 @@ very long hunk header line that should not wrap\n")
      (let ((hunk-content (point)))
        (insert "+this diff body line is long enough to wrap at width twenty\n")
        (let ((hunk-end (point))
              (hunk (magit-hunk-section :type 'hunk))
              (root (magit-section :type 'root)))
          (oset hunk start (copy-marker hunk-start))
          (oset hunk content (copy-marker hunk-content))
          (oset hunk end (copy-marker hunk-end))
          (oset hunk hidden nil)
          (oset root start (point-min-marker))
          (oset root content (point-min-marker))
          (oset root end (point-max-marker))
          (oset root hidden nil)
          (oset root children (list hunk))
          (setq-local magit-root-section root)
          (cl-letf (((symbol-function 'magit-diff-wrap--target-width)
                     (lambda (&optional _win) 20)))
            (magit-diff-wrap-mode 1)
            (should truncate-lines)
            (let ((positions (magit-diff-wrap-test--overlay-positions)))
              (should (> (length positions) 0))
              (dolist (pos positions)
                (should (>= pos hunk-content))
                (should (< pos hunk-end))))
            (magit-diff-wrap-mode -1)
            (should (null (magit-diff-wrap-test--overlay-positions)))))))))

(provide 'magit-diff-wrap-test)
;;; magit-diff-wrap-test.el ends here
