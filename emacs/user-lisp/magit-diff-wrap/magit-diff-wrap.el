;;; magit-diff-wrap.el --- Soft-wrap diff hunk sections in Magit -*- lexical-binding: t; -*-

;; Version: 0.1.0
;; Package-Requires: ((emacs "29.1") (magit "4.0"))
;; Keywords: vc, tools

;;; Commentary:

;; Soft-wrap only diff hunk sections in `magit-status-mode' (or other
;; Magit buffers) using zero-width `before-string' overlays, while
;; keeping `truncate-lines' enabled so headers, file lists, and commit
;; logs stay on single lines.

;;; Code:

(require 'magit-section)
(require 'magit-diff)

(defgroup magit-diff-wrap nil
  "Soft-wrap diff hunk sections in Magit buffers."
  :group 'magit-diff
  :prefix "magit-diff-wrap-")

(defcustom magit-diff-wrap-min-width 20
  "Minimum wrap width in columns."
  :type 'natnum
  :group 'magit-diff-wrap)

(defvar-local magit-diff-wrap--width nil
  "Last window body width used for Magit diff hunk wrapping.")

(defun magit-diff-wrap--line (bol eol width)
  "Insert soft-wrap overlays on the line from BOL to EOL for WIDTH columns."
  (save-excursion
    (goto-char eol)
    (let ((eol-col (current-column)))
      (when (> eol-col width)
        (let ((seg-start bol)
              (seg-col 0))
          (while (and (< seg-start eol)
                      (> (- eol-col seg-col) width))
            (let ((target-col (+ seg-col width)))
              (goto-char seg-start)
              (move-to-column target-col)
              (when (and (> (current-column) target-col)
                         (> (point) (1+ seg-start)))
                (backward-char 1))
              (let* ((hard-pos (max (1+ seg-start) (min (point) eol)))
                     ;; Avoid breaking right after the leading +/-/space diff marker.
                     (ws-bound (if (= seg-start bol)
                                   (min (+ bol 2) hard-pos)
                                 (1+ seg-start)))
                     (break-pos
                      (save-excursion
                        (goto-char hard-pos)
                        (if (re-search-backward "[ \t]" ws-bound t)
                            (1+ (point))
                          hard-pos))))
                (when (< break-pos eol)
                  (let ((ov (make-overlay break-pos break-pos)))
                    (overlay-put ov 'magit-diff-wrap t)
                    (overlay-put ov 'before-string "\n")))
                (goto-char break-pos)
                (setq seg-start break-pos
                      seg-col (current-column))))))))))

(defun magit-diff-wrap--target-width (&optional win)
  "Return the target wrap width in columns for WIN or the buffer's window."
  (let ((w (or (and (window-live-p win) win)
               (get-buffer-window (current-buffer) t)
               (selected-window))))
    (max magit-diff-wrap-min-width (1- (window-body-width w)))))

(defun magit-diff-wrap-hunk (section &optional width)
  "Apply soft-wrap overlays to diff hunk SECTION for WIDTH columns."
  (when (and (magit-hunk-section-p section)
             (not (oref section hidden)))
    (when-let* ((beg (oref section content))
                (end (oref section end)))
      (let ((w (or width (magit-diff-wrap--target-width))))
        (remove-overlays beg end 'magit-diff-wrap t)
        (save-excursion
          (goto-char beg)
          (while (< (point) end)
            (let ((bol (line-beginning-position))
                  (eol (min (line-end-position) end)))
              (magit-diff-wrap--line bol eol w)
              (forward-line 1))))))))

(defun magit-diff-wrap--walk (section width)
  "Recursively wrap visible hunk sections under SECTION for WIDTH columns."
  (unless (oref section hidden)
    (if (magit-hunk-section-p section)
        (magit-diff-wrap-hunk section width)
      (dolist (child (oref section children))
        (magit-diff-wrap--walk child width)))))

(defun magit-diff-wrap-buffer (&optional force win)
  "Wrap all visible diff hunk sections in the current Magit buffer.
When FORCE is non-nil, re-wrap even if the window width has not changed.
WIN, if live, is used to determine the target wrap width."
  (when (and (bound-and-true-p magit-diff-wrap-mode)
             (bound-and-true-p magit-root-section))
    (let ((w (magit-diff-wrap--target-width win)))
      (when (or force (not (eql w magit-diff-wrap--width)))
        (setq magit-diff-wrap--width w)
        (remove-overlays (point-min) (point-max) 'magit-diff-wrap t)
        (magit-diff-wrap--walk magit-root-section w)))))

(defun magit-diff-wrap--on-refresh ()
  "Re-wrap diff hunks after a Magit buffer refresh."
  (magit-diff-wrap-buffer t))

(defun magit-diff-wrap--on-window-change (win)
  "Re-wrap diff hunks when WIN's width changes."
  (magit-diff-wrap-buffer nil win))

(defun magit-diff-wrap--after-show (section)
  "Wrap diff hunk SECTION after it is shown."
  (when (and (bound-and-true-p magit-diff-wrap-mode)
             (magit-hunk-section-p section))
    (magit-diff-wrap-hunk section)))

;;;###autoload
(define-minor-mode magit-diff-wrap-mode
  "Soft-wrap only diff hunk sections in Magit buffers."
  :lighter nil
  (if magit-diff-wrap-mode
      (progn
        (setq-local truncate-lines t)
        (setq magit-diff-wrap--width nil)
        (advice-add 'magit-section-show :after #'magit-diff-wrap--after-show)
        (add-hook 'magit-refresh-buffer-hook #'magit-diff-wrap--on-refresh nil t)
        (add-hook 'window-size-change-functions #'magit-diff-wrap--on-window-change nil t)
        (magit-diff-wrap-buffer t))
    (remove-hook 'magit-refresh-buffer-hook #'magit-diff-wrap--on-refresh t)
    (remove-hook 'window-size-change-functions #'magit-diff-wrap--on-window-change t)
    (remove-overlays (point-min) (point-max) 'magit-diff-wrap t)
    (setq magit-diff-wrap--width nil)))

(provide 'magit-diff-wrap)
;;; magit-diff-wrap.el ends here
