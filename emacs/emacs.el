;; -*- lexical-binding: t; no-byte-compile: t; -*-

(defconst my/core-emacs-dir
  (when-let* ((file (or load-file-name buffer-file-name)))
    (file-name-directory file))
  "Directory containing dotcore's `emacs.el'.")

(when init-file-debug
  ;; Helper to get time since initialization started
  (defun my/time-from-init ()
    (float-time
     (time-subtract (current-time) before-init-time)))

  ;; Variables for tracking require calls
  (defvar my/debug-require-depth 0)
  (defvar my/debug-require-report '())

  ;; Advise 'require' to log calls with indentation and timing
  (define-advice require
      (:around (orig-func &rest args) logging)
    (let ((pkg (nth 0 args)))
      (let ((str
             (format "%s[%.5f] require: %s"
                     (make-string my/debug-require-depth ?\s)
                     (my/time-from-init) pkg)))
        (add-to-list 'my/debug-require-report str t)
        (message str)))
    (setq my/debug-require-depth (1+ my/debug-require-depth))
    (apply orig-func args)
    (setq my/debug-require-depth (1- my/debug-require-depth)))

  ;; Enable debug-on-error immediately
  (toggle-debug-on-error)

  ;; Enable and report use-package statistics after init
  (setopt use-package-compute-statistics t)
  (add-hook 'after-init-hook #'use-package-report))

(unless custom-file
  (setopt custom-file (locate-user-emacs-file "custom.el")))

;; Create the custom file if it doesn't exist
(unless (file-exists-p custom-file)
  (write-region "" nil custom-file))

;; Load the customizations from the file
(load custom-file)

(define-advice startup-echo-area-message
    (:override (&rest args) emacs-init-time)
  (format "Emacs init time: %s" (emacs-init-time)))

(use-package use-package
  :config
  (setopt use-package-always-ensure t
          use-package-always-defer t
          use-package-hook-name-suffix nil
          use-package-verbose t))

;; for :diminish support (hiding minor modes in mode line)
(use-package diminish)

(use-package gcmh
  :diminish
  :init (gcmh-mode 1))

(use-package exec-path-from-shell
  :if (memq window-system '(mac ns))
  :demand t
  :config
  (exec-path-from-shell-initialize))

(setopt inhibit-startup-screen t)
(setopt initial-scratch-message ";; scratch buffer\n\n")

(add-hook 'emacs-startup-hook
          (lambda ()
            (when (and (not (buffer-file-name))
                       (not (derived-mode-p 'dired-mode))
                       (project-current))
              (dired default-directory))))

;; (setopt initial-scratch-message ";; Run M-x lisp-interaction-mode for Lisp programming.\n\n")
;; (setopt initial-major-mode 'fundamental-mode)

;; Use shorter "y" or "n" to confirm killing emacs.
(setopt confirm-kill-emacs 'y-or-n-p)

;; When using `emacsclient`, confirm before closing the client frame.
(define-advice server-save-buffers-kill-terminal
    (:before (&rest _args) warn-before-killing)
  "Ask whether you really want to `server-save-buffers-kill-terminal'."
  (unless (y-or-n-p "Close the client frame?")
    (user-error "Aborted")))

;; Don't pop up UI dialogs when prompting
(setopt use-dialog-box nil)

(use-package package
  :config
  (add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)

  ;; prefer gnu and nongnu over melpa
  (setopt package-archive-priorities
        '(("gnu"      . 20)
          ("nongnu"   . 10)
          ("melpa"    . 0))))

;; Note: the value ("built-in") could actually be any string that does
;; not match a package archive in `package-archives'.
(setopt package-pinned-packages '((org . "built-in")))

(setopt native-comp-async-report-warnings-errors nil)

(defvar my/overrides-mode-map (make-sparse-keymap)
  "Keymap for the `my/overrides-mode'.")

(define-minor-mode my/overrides-mode
  "Activate the `my/overrides-mode-map'."
  :global t
  :init-value nil
  :keymap my/overrides-mode-map)

;; Force it into emulation-mode-map-alists for ultimate precedence
(add-to-list 'emulation-mode-map-alists
             `((my/overrides-mode . ,my/overrides-mode-map)))

(my/overrides-mode 1)

(defun my/minor-mode-advice (key command)
  (keymap-set my/overrides-mode-map key command))

;; Only mirrors 2-arg `keymap-global-set' calls (not `use-package :bind' or
;; `keymap-global-unset'). `emulation-mode-map-alists' gives these highest
;; precedence over minor and major mode maps.
(advice-add 'keymap-global-set :after #'my/minor-mode-advice)

;; Disable some Emacs's default keybindings.
(dolist (key '(; "C-v"    ; scroll-up-command    (Chrome OS: Launcher + <up>)
               ; "M-v"    ; scroll-down-command  (Chrome OS: Launcher + <down>)
               ; "C-n"    ; next-line            (Chrome OS: <down>)
               ; "C-p"    ; previous-line        (Chrome OS: <up>)
               ; "C-f"    ; next-char            (Chrome OS: <right>)
               ; "C-b"    ; previous-char        (Chrome OS: <left>)
               ; "C-s"    ; isearch-forward
               ; "C-l"    ; recenter
               ; "C-o"    ; open-line
               ; "C-x C-o" ; delete-blank-lines
               ; "M-l"    ; downcase-word
               ; "M-u"    ; upcase-word
               ; "C-t"    ; switch-char
               ; "C-j"    ; electric-newline-and-maybe-indent
               ; "M-j"    ; default-indent-new-line
               "C-z"      ; suspend-frame
               "C-x m"    ; compose-mail
               ))
  (keymap-global-unset key))

;; Disable the "numeric argument". When used, I use the =C-u= prefix.
;; (dolist (prefix '("M-" "C-M-"))
;;   (keymap-global-unset (concat prefix "-"))
;;   (dotimes (i 10)
;;     (keymap-global-unset (concat prefix (number-to-string i)))))

(use-package display-line-numbers
  :hook (prog-mode-hook . display-line-numbers-mode)
  ;; :config (setopt display-line-numbers-type 'relative)
  )

(use-package display-fill-column-indicator
  :hook (prog-mode-hook . display-fill-column-indicator-mode))

;; Set fill column to 80. The default 70 is too small nowaday.
(setopt fill-column 80)

(use-package hl-line
  ; Highlight the current row for tabulated-list-mode and org-agenda-mode.
  :hook ((prog-mode-hook tabulated-list-mode-hook org-agenda-mode-hook) . hl-line-mode))

(add-hook 'yaml-mode-hook (lambda () (run-hooks 'prog-mode-hook)))
(add-hook 'conf-mode-hook (lambda () (run-hooks 'prog-mode-hook)))
(add-hook 'jinja2-mode-hook (lambda () (run-hooks 'prog-mode-hook)))

(use-package goto-addr
  :hook (prog-mode-hook . goto-address-prog-mode)
  :init (global-goto-address-mode 1))

(use-package paren
  :init (setopt show-paren-delay 0.0))

(use-package emacs
  :diminish visual-line-mode
  :hook ((text-mode-hook help-mode-hook diff-mode-hook) . visual-line-mode))

(defun my/truncate-lines ()
  (setq-local truncate-lines t))
(add-hook 'prog-mode-hook #'my/truncate-lines)

(defun my/show-trailing-whitespace()
  (setq-local show-trailing-whitespace t))

(add-hook 'find-file-hook #'my/show-trailing-whitespace)

(use-package editorconfig
  :init
  (editorconfig-mode 1))

(use-package imenu
  :custom
  (imenu-auto-rescan t))

(use-package view
  :custom
  (view-read-only t))

(setopt indent-tabs-mode nil)

;; In case tab is used for indentation, use 2 as the width.
(setopt tab-width 2)

(setopt sentence-end-double-space nil)

(use-package delsel
  :init (delete-selection-mode +1))

;; Mouse middle-click yanks where the point is, not where the mouse is.
(setopt mouse-yank-at-point t)

(setopt scroll-error-top-bottom t)

;; Scroll just enough text to bring point into view and never centers point.
(setopt scroll-conservatively 101)

;; Update the scroll amount with meta, from window height to 5.

(use-package mwheel
  :ensure emacs
  :demand
  :config
  (setcdr (assoc '(meta) mouse-wheel-scroll-amount) 5))

;; Use M-p, M-n to "scroll" (actually, move lines).
(defun my/next-line () (interactive) (next-line 10))
(defun my/previous-line () (interactive) (previous-line 10))

(keymap-global-set "M-p" #'my/previous-line)
(keymap-global-set "M-n" #'my/next-line)
;; (keymap-global-set "<prior>" #'my/previous-line)
;; (keymap-global-set "<next>" #'my/next-line)

;; move line up
(defun my/move-line-up ()
  (interactive)
  (when (> (line-number-at-pos) 1)
    (transpose-lines 1)
    (previous-line 2)))

;; move line down
(defun my/move-line-down ()
  (interactive)
  (when (< (line-number-at-pos) (count-lines (point-min) (point-max)))
    (next-line 1)
    (transpose-lines 1)
    (previous-line 1)))

(keymap-global-set "M-S-<up>" #'my/move-line-up)
(keymap-global-set "M-S-<down>" #'my/move-line-down)

(setopt kill-whole-line t)

(setopt kill-do-not-save-duplicates t)

(use-package whole-line-or-region
  :diminish whole-line-or-region-local-mode
  :init (whole-line-or-region-global-mode))

(define-advice comment-line
    (:around (orig-func &rest args) with-save-excursion)
  "`comment-line' without forwarding 1 line."
  (save-excursion (apply orig-func args)))

(define-advice replace-string
    (:around (orig-fun &rest args) with-case-fold-search-nil)
  (let ((case-fold-search nil))
    (apply orig-fun args)))

(defvar my/save-buffer-with-thread nil
  "If non-nil, execute save-buffer with thread so it does not block the UI.
Disabled by default (nil).")

(defvar my/save-buffer-with-whitespace-cleanup t)

(defun my/toggle-save-buffer-with-whitespace-cleanup()
  (interactive)
  (setopt my/save-buffer-with-whitespace-cleanup
        (not my/save-buffer-with-whitespace-cleanup))
  (if my/save-buffer-with-whitespace-cleanup
      (message "Whitespace cleanup enabled.")
    (message "Whitespace cleanup disabled.")))

(define-advice save-buffer
    (:around (orig-func &rest args) with-thread-and-delete-trailing-whitespaces)
  (unless (or (buffer-file-name)                       ; regular buffer
              (buffer-file-name (buffer-base-buffer))) ; indirect buffer
    (user-error "Use 'M-x write-file' to save this buffer."))

  ;; Disable (whitespace-cleanup) when:
  ;; - in diff-mode
  ;; - at end-of-buffer (avoid stripping trailing newlines while still typing)
  ;; - at end-of-line right after a space (still editing the line)
  (when (and my/save-buffer-with-whitespace-cleanup
             (not (derived-mode-p 'diff-mode))
             (not (eobp))     ; end-of-buffer
             (not (and (eolp) ; end-of-line
                   (eq (char-after (1- (point))) ?\s))))
    (whitespace-cleanup))

  (if (and my/save-buffer-with-thread
           (not (file-remote-p default-directory))
           ;; Editing with a thread can prevent a buffer from being killed.
           ;; Disable threading on `with-editor-mode' because its
           ;; `with-editor-finish' need to kill the buffer.
           (not (bound-and-true-p with-editor-mode)))
      (make-thread
       (condition-case err
           (apply orig-func args)
         (error
          (message "Error from my/save-buffer-advice %S" err)
          nil))
       "my/save-buffer-advice")
    (apply orig-func args)))

(use-package files
  :ensure emacs
  :hook (find-file-hook . auto-save-visited-mode)
  :config
  ;; auto-save file name conversion.
  (setopt auto-save-file-name-transforms
        `((".*" ,(expand-file-name "auto-save-list" user-emacs-directory) t)))

  ;; Auto save buffer if idled for 2 seconds.
  (setopt auto-save-visited-interval 2))

(use-package autorevert
  :diminish auto-revert-mode
  :demand
  :config
  ;; Uncomment to use a timer instead of file notification.
  ;; (setopt auto-revert-use-notify nil)
  ;; (setopt auto-revert-interval 2)

  ;; Watch and reload the file changed on the disk.
  (setopt auto-revert-remote-files t)

  (setopt auto-revert-avoid-polling t) ; do not poll when possible.

  ;; Do not generate any messages.
  (setopt auto-revert-verbose nil)

  ;; Auto-refresh Dired buffers when revisiting or on disk changes.
  (setopt dired-auto-revert-buffer t)
  ;; To make auto-revert mode work with dir.
  (setopt global-auto-revert-non-file-buffers t)

  (global-auto-revert-mode))

;; Do not create lock files (prefix ".#").
;; https://www.gnu.org/software/emacs/manual/html_node/emacs/Interlocking.html
(setopt create-lockfiles nil)

(defun my/revert-all-buffers ()
  "Refreshes all open buffers from their respective files"
  (interactive)
  (let* ((list (buffer-list))
         (buffer (car list)))
    (while buffer
      (when (and (buffer-file-name buffer)
                 (not (buffer-modified-p buffer)))
        (set-buffer buffer)
        (revert-buffer t t t))
      (setq list (cdr list))
      (setq buffer (car list))))
  (message "Refreshed open files"))

;; Save backup files to a dedicated directory.
(setopt backup-directory-alist `(("." . ,(expand-file-name "backups" user-emacs-directory))))

;; Use copying to create backup files.
;;
;; The default is nil, which means Emacs moves file to backup and then copy it
;; back. First seen on https://idiomdrottning.org/bad-emacs-defaults.
(setopt backup-by-copying t)

;; Make numeric backup versions unconditionally.
(setopt version-control t)

;; Do not delete backup files.
(setopt delete-old-versions -1)

;; Back up files even covered by version control.
(setopt vc-make-backup-files t)

;; rename-visited-file is introduced in Emacs 29.
(keymap-global-set "C-x R" #'rename-visited-file)

(defun my/delete-file-and-buffer ()
  "Kills the current buffer and deletes the file it is visiting."
  (interactive)
  (if-let* ((filename (buffer-file-name)))
      (when (y-or-n-p (concat "Do you really want to delete file " filename " ?"))
        (delete-file filename)
        (message "Deleted file %s." filename)
        (kill-buffer))
    (message "Not a file visiting buffer!")))

(keymap-global-set "C-x K" #'my/delete-file-and-buffer)

(defun my/show-and-copy-path (&optional arg)
  "Show and copy the path to the current file or Dired directory in the
minibuffer. Returns the relative path if it is inside a project.el's
root; otherwise, returns the absolute path. With prefix argument ARG,
always copy the absolute path."
  (interactive "P")
  (let* ((file-name (or (buffer-file-name)
                        (and (derived-mode-p 'dired-mode)
                             (dired-current-directory))))
         (path-to-copy file-name))
    (unless file-name (user-error "Buffer not visiting a file or directory"))

    (unless arg
      (when (and (fboundp 'project-current)
                 (project-current))
        (let ((project-root (project-root (project-current))))
          (when (file-in-directory-p file-name project-root)
            ;; note: must use setq here.
            (setq path-to-copy (file-relative-name file-name project-root))))))

    (kill-new path-to-copy)
    (unless (display-graphic-p)
      (clipetty--emit (clipetty--osc path-to-copy t)))
    (minibuffer-message "%s" path-to-copy)))

(keymap-global-set "C-c n" #'my/show-and-copy-path)

(use-package recentf
  :demand
  :config
  ;; =recentf-mode= startup latency is large when there is tramp file.
  ;; Exclude them by checking ":".
  (add-to-list 'recentf-exclude ":")

  (recentf-mode +1))

;; Remember and restore the last cursor location of opened files
(use-package saveplace
  :demand
  :config
  ;; =save-place-mode= startup latency is large when there is tramp file.
  ;; Exclude them by checking ":".
  (setopt save-place-ignore-files-regexp (format ":\\|\\(%s\\)" save-place-ignore-files-regexp))
  (save-place-mode 1))

(use-package yasnippet
  :autoload (yas-insert-snippet yas-new-snippet)
  :config
  (yas-global-mode 1))

(use-package yasnippet-snippets
  :after yasnippet)

(use-package transient
  :bind ("C-c s" . my/transient-snippet-dispatch)
  :config
  (defun my/insert-current-date ()
    "Insert today's date in Org inactive format."
    (interactive)
    (insert (format-time-string "[%Y-%m-%d %a]")))

  (defun my/insert-zero-width-space ()
    "Insert the zero width space."
    (interactive)
    (insert "\u200b"))

  (transient-define-prefix my/transient-snippet-dispatch ()
    "Snippet and Date Dispatcher"
    [["Snippets"
      ;; wrap in a lambda to avoid loading yasnippet for my/insert-current-date.
      ("i" "Insert Snippet" (lambda () (interactive) (yas-insert-snippet)))
      ("n" "New Snippet"    (lambda () (interactive) (yas-new-snippet)))]
     ["Dates"
      ("d" "Insert Today"   my/insert-current-date)]
     ["Special Char"
      ("z" "Zero Width Space" my/insert-zero-width-space)]
     ]))

;; Use year/month/day
(setopt calendar-date-style 'iso)

;; Disable the alarm bell (https://www.emacswiki.org/emacs/AlarmBell).
(setopt ring-bell-function 'ignore)

(defun my/set-fonts (default-font-name
                     default-font-height
                     cjk-font-name
                     cjk-font-scale
                     emoji-font-name
                     emoji-font-scale)
  "Helper function to set the default, CJK and Emoji fonts."
  ;; Set the default font
  (when (member default-font-name (font-family-list))
    (set-face-attribute 'default nil
                        :family default-font-name
                        :height default-font-height)
    (set-frame-font default-font-name nil t))

  ;; Set the CJK font in the default fontset.
  (when (member cjk-font-name (font-family-list))
    (dolist (script (list 'han 'kana 'cjk-misc))
      (set-fontset-font t script cjk-font-name)))

  ;; Set the Emoji font in the default fontset.
  (when (member emoji-font-name (font-family-list))
    (set-fontset-font t 'emoji emoji-font-name))

  ;; Rescale the CJK and emoji fonts.
  (dolist (entry `((,(regexp-quote cjk-font-name) . ,cjk-font-scale)
                   (,(regexp-quote emoji-font-name) . ,emoji-font-scale)))
    (setf (alist-get (car entry) face-font-rescale-alist nil nil #'equal)
          (cdr entry))))

(defun my/apply-fonts ()
  "Apply platform font settings to the current graphical frame."
  (when (display-graphic-p)
    ;; Different computers might need different scaling factors with the
    ;; same fonts.
    (cond
     ;; MacOS, HiDPI
     ((eq system-type 'darwin)
      (my/set-fonts
       "Menlo" 140
       "Hiragino Sans GB" 1.2
       "Apple Color Emoji" 0.9))
     ;; Default Linux
     (t
      (my/set-fonts
       "Source Code Pro" 100
       ;; "Hack" 100
       "WenQuanYi Micro Hei" 1.25
       "Noto Color Emoji" 1.00)))))

;; In daemon mode, no GUI frame exists at startup so `(font-family-list)' is empty;
;; defer font configuration until each frame is created.
(if (daemonp)
    (add-hook 'after-make-frame-functions
              (lambda (frame)
                (with-selected-frame frame
                  (my/apply-fonts))))
  (my/apply-fonts))

;; in case the font is not installed.
;; (set-face-attribute 'default nil :height 100)
;; (set-face-attribute 'default nil :height 140)
;; (set-face-attribute 'default nil :height 200)

(use-package modus-themes
  :demand
  :bind
  ("<f5>" . modus-themes-toggle)
  ("<f6>" . modus-themes-toggle)
  :config
  (setopt modus-themes-to-toggle
        ;; (light, dark)
        '(modus-operandi modus-vivendi-tinted))

  (setopt modus-themes-headings
        '((agenda-date . (1.2))))

  ;; color override
  (setopt modus-themes-common-palette-overrides
        '(;; Heading
          (fg-heading-1 blue)
          (fg-heading-2 cyan)

          ;; Org Block
          (bg-prose-block-contents bg-blue-nuanced)
          (bg-prose-block-delimiter bg-lavender)
          (fg-prose-block-delimiter fg-main)))

  ;; face override
  (defun my/modus-themes-custom-faces (&rest _)
    (modus-themes-with-colors
      (custom-set-faces
       ;; [2026-01-01 Thu] fix a missing handling in modus for org-hide
       `(org-hide
         ((,c :foreground ,bg-main)))

       ;; [2026-03-01 Thu] make the hidden hash the same color with modus theme.
       `(markdown-indent-mode-hide-hash
         ((,c :foreground ,bg-main)))

       ;; Add "padding" to the header line
       `(header-line
         ((,c
           :background ,bg-mode-line-inactive
           :underline (:style line :position t :color ,border)
           :box (:line-width 2 :color ,bg-dim))))

       ;; keep the underline when inactive (since Emacs 31)
       `(header-line-inactive
         ((,c
           :underline (:style line :position t :color ,border)
           :box (:line-width 2 :color ,bg-dim))))

       ;; tab bar
       `(tab-bar
         ((,c :foreground "#ffffff" :background "#0d0e1c"
              :underline (:style line :position t :color ,border)))) ; bg-active
       `(tab-bar-tab ((,c :foreground "#ffffff" :background "#4a4f69"))) ; bg-active
       `(tab-bar-tab-inactive ((,c :foreground "#ffffff" :background "#0d0e1c"))) ; bg-main

       ;; Active Tab Line
       `(tab-line
         ((,c
           :underline (:style line :position t :color ,border)
           :box (:line-width 10 :color ,bg-dim))))

       ;; Inactive Tab Line
       `(tab-line-tab
         ((,c
           :underline (:style line :position t :color ,border)
           :box (:line-width 10 :color ,bg-dim))))

       `(tab-line-tab-inactive
         ((,c
           :underline (:style line :position t :color ,border)
           :box (:line-width 10 :color ,bg-dim))))
       `(eshell-ls-directory
         ((,c :weight bold)))
       `(eshell-ls-symlink
         ((,c :foreground ,cyan :weight bold :underline nil)))
       )))
  (add-hook 'modus-themes-after-load-theme-hook #'my/modus-themes-custom-faces)

  (defun my/apply-theme (appearance)
    "Load theme, taking current system APPEARANCE into consideration."
    (pcase appearance
      ('light (modus-themes-load-theme (nth 0 modus-themes-to-toggle)))
      ('dark (modus-themes-load-theme (nth 1 modus-themes-to-toggle)))))


  (if (and (eq system-type 'darwin)
           (boundp 'ns-system-appearance)
           (display-graphic-p))
      (add-hook 'ns-system-appearance-change-functions #'my/apply-theme)

      ;; Use 'dark theme between 7pm and 7am.
      (my/apply-theme
       (let ((hour (string-to-number (format-time-string "%H" (current-time)))))
         (if (or (>= hour 19) (< hour 7)) 'dark 'light)))))

(use-package breadcrumb
  :init
  (defun my/breadcrumb-local-mode-maybe ()
    "Enable `breadcrumb-local-mode' when `header-line-format' is a list (or nil).
Avoids `wrong-type-argument listp' in modes like `nov-mode' that set
`header-line-format' to a string."
    (when (listp header-line-format)
      (breadcrumb-local-mode 1)))
  (add-hook 'find-file-hook #'my/breadcrumb-local-mode-maybe)
  :config
  (setopt breadcrumb-imenu-max-length 1.0)
  (setopt breadcrumb-project-max-length 1.0)

  ;; Make Org heading style the same.
  ;; https://github.com/joaotavora/breadcrumb/issues/35
  (defun breadcrumb-org-crumbs ()
    "Get the chain from the top level heading down to current heading."
    (unless (org-before-first-heading-p)
      (org-format-outline-path (org-get-outline-path t)
                               (1- (frame-width)) ; width
                               nil                ; prefix
                               " > ")))           ; separator

  (define-advice breadcrumb--header-line
    (:override (&rest args) support-org-mode)
    "Helper for `breadcrumb-headerline-mode'."
    (let* ((imenu-crumbs (if (derived-mode-p 'org-mode)
                             'breadcrumb-org-crumbs
                           'breadcrumb-imenu-crumbs))
           (x (cl-remove-if
               #'seq-empty-p (mapcar #'funcall
                                     `(breadcrumb-project-crumbs ,imenu-crumbs)))))
      (mapconcat #'identity x (propertize " : " 'face 'breadcrumb-face)))))

(use-package emacs
  :init
  (menu-bar-mode -1)
  (when (featurep 'scroll-bar)
    (scroll-bar-mode -1))
  (when (featurep 'tool-bar)
    (tool-bar-mode -1))
  (column-number-mode))

;; Set the cursor color to red.
(set-face-attribute 'cursor nil :background "#ff5f59")

(use-package winner
  :init (winner-mode +1))

(defun my/other-window-backward ()
  (interactive)
  (other-window -1))

(keymap-global-set "M-o" #'other-window)
(keymap-global-set "M-i" #'my/other-window-backward)

(use-package windmove
  :disabled
  :bind
  ("C-M-<up>" . 'windmove-up)
  ("C-M-<down>" . 'windmove-down)
  ("C-M-<left>" . 'windmove-left)
  ("C-M-<right>" . 'windmove-right)
  :config
  (with-eval-after-load "org"
    ;; Reserve =C-c <arrow>= for ='windmove= in Org
    (dolist (arrow '("left" "right" "up" "down"))
      (keymap-unset org-mode-map (format "C-c <%s>" arrow)))))

(use-package ace-window
  :disabled
  :custom
  (aw-keys '(?a ?s ?d ?f ?g ?h ?j ?k ?l))
  (aw-scope 'frame))

(use-package transient
  :bind
  ("C-x =" . my/window-resize)
  :config
  (transient-define-prefix my/window-resize ()
    "Resize windows interactively."
    [:description
     (lambda ()
       (format "Window: %d×%d  Frame: %d×%d"
               (window-width) (window-height)
               (frame-width) (frame-height)))
     [("<right>" "→ wider"    (lambda () (interactive) (window-resize (selected-window)  1 t)) :transient t)
      ("<left>"  "← narrower" (lambda () (interactive) (window-resize (selected-window) -1 t)) :transient t)
      ("<down>"  "↓ taller"   (lambda () (interactive) (window-resize (selected-window)  1))   :transient t)
      ("<up>"    "↑ shorter"  (lambda () (interactive) (window-resize (selected-window) -1))   :transient t)]
     [("S-<right>" "→→ wider×5"    (lambda () (interactive) (window-resize (selected-window)  5 t)) :transient t)
      ("S-<left>"  "←← narrower×5" (lambda () (interactive) (window-resize (selected-window) -5 t)) :transient t)
      ("S-<down>"  "↓↓ taller×5"   (lambda () (interactive) (window-resize (selected-window)  5))   :transient t)
      ("S-<up>"    "↑↑ shorter×5"  (lambda () (interactive) (window-resize (selected-window) -5))    :transient t)]
     [("=" "balance" balance-windows :transient t)
      ("q" "quit"    transient-quit-all)]]))

(defun my/toggle-current-window-dedication ()
  (interactive)
  (let* ((window (selected-window))
         (dedicated (window-dedicated-p window)))
    (set-window-dedicated-p window (not dedicated))
    (message "Window %sdedicated to %s"
             (if dedicated "no longer " "")
             (buffer-name))))
;; (keymap-global-set "<f10>" #'my/toggle-current-window-dedication)

;; [2026-04-18 Sat] trying to replace with the manual balance-windows.
;; All windows in the frame resize proportionally
(setopt window-combination-resize t)

(defun my/split-window-below ()
  (interactive)
  (split-window-below)
  (unless (derived-mode-p 'exwm-mode)
    ;; (balance-windows (window-main-window))
    (other-window 1)))

(defun my/split-window-right ()
  (interactive)
  (split-window-right)
  (unless (derived-mode-p 'exwm-mode)
    ;; (balance-windows (window-main-window))
    (other-window 1)))

(keymap-global-set "C-x 2" #'my/split-window-below)
(keymap-global-set "C-x 3" #'my/split-window-right)

;; The commented code using advice can affect function that handle
;; "other-window" by itself like =org-todo=.
;; (defun my/split-window-advice (&rest args) (other-window 1))
;; (advice-add 'split-window-below :after #'my/split-window-advice)
;; (advice-add 'split-window-right :after #'my/split-window-advice)
;; (advice-add 'delete-window :after #'balance-windows)

(keymap-global-set "C-x -" #'my/split-window-below)
(keymap-global-set "C-x |" #'my/split-window-right)

;; When nil, `split-window-sensibly' is not allowed to split window vertically.
;; e.g., when going to the heading from org-agenda.
(setopt split-height-threshold nil)

;; Update `split-width-threshold' to 0.55 of the main window width so a single
;; main window splits horizontally into at most two windows (both with and
;; without side windows open).
(defun my/update-split-width-threshold ()
  (setopt split-width-threshold (round (* (window-total-width (window-main-window)) 0.55))))

;; Update the `split-width-threshold' whenever the window configuration is
;; changed.
(add-hook 'window-configuration-change-hook #'my/update-split-width-threshold)

(defun my/side-window-config
    (direction slot condition)
  "Returns the side window config of CONDITION in DIRECTION SLOT."
  (let* ((config-slot (or slot 0)))
    `(,condition
      (display-buffer-in-side-window)
      (side . ,direction)
      (slot . ,config-slot)
      (window-width . 0.3333)
      ;; Slot 0 fills the side height and is reachable with `other-window'.
      ;; Higher slots get 0.2 height and are skipped by `other-window'.
      (window-height . ,(if (not (eq config-slot 0)) 0.2))
      (dedicated . t)
      (window-parameters
       .
       (;; `other-window'. can switch to side window in slot 0.
        (no-other-window . ,(not (eq config-slot 0)))
        ;; `delete-other-windows' cannot delete side window.
        (no-delete-other-windows . t))))))

;; TODO: migrate to setopt. Emacs 30 seems to have typing issue.
(setq display-buffer-alist
      `(;; right side window
        ,(my/side-window-config
          'right 0
          '(or . ((derived-mode . help-mode)
                  ;; (derived-mode . Info-mode)
                  (derived-mode . message-buffer-mode)

                  ;; magit
                  (derived-mode . magit-status-mode)
                  "COMMIT_EDITMSG" ; git commit message

                  ;; vc (check major mode does not quite work)
                  "*vc-dir*"
                  "*vc-diff*"

                  ;; gptel buffer
                  (lambda (buffer _args)
                    (with-current-buffer buffer
                      (and (boundp 'gptel-mode) gptel-mode)))

                  ;; agent shell
                  (derived-mode . agent-shell-mode)

                  "*xref*")))

        ;; right side window (slot 1)
        ,(my/side-window-config
          'right 1
          '(or . (
                  ;; agent-shell-prompt-compose
                  (derived-mode . agent-shell-viewport-edit-mode))))

        ;; bottom side window
        ,(my/side-window-config
          'bottom 0
          '(or . ((derived-mode . compilation-mode)
                  (derived-mode . shell-mode)
                  (derived-mode . term-mode)
                  "*eshell*"
                  "*vterm*")))

        ;; do not display this window
        ("*Async Shell Command*"
         (display-buffer-no-window))))

(keymap-global-set "M-`" #'window-toggle-side-windows)
;; for mac os
(keymap-global-set "M-0" #'window-toggle-side-windows)

(defun my/has-side-windows ()
  "Whether the current frame has side windows showing."
  (not (frame-root-window-p (window-main-window))))

(defun my/get-window-side ()
  "Return the side of the current window."
  (window-parameter (selected-window) 'window-side))

(define-advice display-buffer
    (:before (&rest args) ensure-side-window-dedicated)
  "If on a side window, ensure it is dedicated so that it won't be used by `display-buffer'."
  ;; e.g., Otherwise, `org-agenda' throws error "cannot make side window the only window"
  (when (my/get-window-side)
    (set-window-dedicated-p (selected-window) t)))

(use-package avy
  :bind ("M-g M-g" . avy-goto-char))

(use-package vertico
  :bind
  (:map vertico-map
        ([escape] . minibuffer-keyboard-quit)
        ("<prior>" . vertico-scroll-down)
        ("<next>" . vertico-scroll-up))
  :init
  (vertico-mode)
  (setopt vertico-count 25))

;; Persist history over Emacs restarts. Vertico sorts by history position.
(use-package savehist
  :init (savehist-mode))

;; Add prompt indicator to `completing-read-multiple'.
;; We display [CRM<separator>], e.g., [CRM,] if the separator is a comma.
(define-advice completing-read-multiple
    (:filter-args (args) vertico)
  (cons (format "[CRM%s] %s"
                (replace-regexp-in-string
                 "\\`\\[.*?]\\*\\|\\[.*?]\\*\\'" ""
                 crm-separator)
                (car args))
        (cdr args)))

;; Do not allow the cursor in the minibuffer prompt
(setopt minibuffer-prompt-properties
      '(read-only t cursor-intangible t face minibuffer-prompt))
(add-hook 'minibuffer-setup-hook #'cursor-intangible-mode)

;; Emacs 28: Hide commands in M-x which do not work in the current mode.
;; Vertico commands are hidden in normal buffers.
(setopt read-extended-command-predicate
      #'command-completion-default-include-p)

;; Enable recursive minibuffers
(setopt enable-recursive-minibuffers t)

;; Optionally use the `orderless' completion style.
(use-package orderless
  :init
  ;; Configure a custom style dispatcher (see the Consult wiki)
  ;; (setopt orderless-style-dispatchers '(+orderless-dispatch)
  ;;       orderless-component-separator #'orderless-escapable-split-on-space)
  (setopt completion-styles '(orderless basic)
        completion-category-defaults nil
        completion-category-overrides '((file (styles partial-completion)))))

(use-package consult
  :autoload (consult--read)
  :bind
  ([remap isearch-forward] . consult-line) ; experimenting reserving C-f to cursor.
  ("C-c i i" . consult-imenu)
  ("C-c i o" . my/consult-org)
  ("C-c i r" . consult-recent-file)
  ("C-c i b" . consult-bookmark)

  ("C-x b" . consult-buffer)                ;; orig. switch-to-buffer
  ("C-x p b" . consult-project-buffer)      ;; orig. project-switch-to-buffer
  ("M-y" . consult-yank-pop)                ;; orig. yank-pop
  ("M-g g" . consult-goto-line)             ;; orig. goto-line
  :init
  (with-eval-after-load "org"
    (keymap-set org-mode-map "C-c i i" #'consult-org-heading))
  (with-eval-after-load "org-agenda"
    (keymap-set org-agenda-mode-map "C-c i i" #'consult-org-agenda))
  :config
  (setopt consult-line-start-from-top nil)

  ;; Full text search the whole org directory
  (defun my/consult-org (arg)
    "Consult the org agenda headings. If prefix is provided, performs full text search."
    (interactive "P")
    (if arg
        ;; "--no-ignore-vcs" : inbox.org can also be search.
        ;; "-t org" :  only search for org file.
        (let ((consult-ripgrep-args (concat consult-ripgrep-args " --no-ignore-vcs" " -t org")))
          (consult-ripgrep org-directory ""))
      (consult-org-agenda "LEVEL<=3"))))

;; Use 'consult-xref as the xref functions.
(use-package consult-xref
  :ensure consult
  :after xref
  :init
  (setopt xref-show-xrefs-function #'consult-xref)
  (setopt xref-show-definitions-function #'consult-xref))

(use-package wgrep)

(use-package embark
  :bind
  (("M-SPC" . embark-act)         ;; pick some comfortable binding
   ("C-c b" . embark-act)         ;; pick some comfortable binding (for macOS)
   ("C-h B" . embark-bindings)) ;; alternative for "describe-bindings"

  :init
  ;; Optionally replace the key help with a completing-read interface
  (setopt prefix-help-command #'embark-prefix-help-command)

  :config
  ;; Hide the mode line of the Embark live/completions buffers
  (add-to-list 'display-buffer-alist
               '("\\`\\*Embark Collect \\(Live\\|Completions\\)\\*"
                 nil
                 (window-parameters (mode-line-format . none)))))

;; Consult users will also want the embark-consult package.
(use-package embark-consult
  :hook (embark-collect-mode-hook . consult-preview-at-point-mode))

(defun embark-which-key-indicator ()
  "An embark indicator that displays keymaps using which-key.
The which-key help message will show the type and value of the
current target followed by an ellipsis if there are further
targets."
  (lambda (&optional keymap targets prefix)
    (if (null keymap)
        (which-key--hide-popup-ignore-command)
      (which-key--show-keymap
       (if (eq (plist-get (car targets) :type) 'embark-become)
           "Become"
         (format "Act on %s '%s'%s"
                 (plist-get (car targets) :type)
                 (embark--truncate-target (plist-get (car targets) :target))
                 (if (cdr targets) "…" "")))
       (if prefix
           (pcase (lookup-key keymap prefix 'accept-default)
             ((and (pred keymapp) km) km)
             (_ (key-binding prefix 'accept-default)))
         keymap)
       nil nil t (lambda (binding)
                   (not (string-suffix-p "-argument" (cdr binding))))))))

(setopt embark-indicators
      '(embark-which-key-indicator
        embark-highlight-indicator
        embark-isearch-highlight-indicator))

(define-advice embark-completing-read-prompter
    (:around (orig-func &rest args) embark-hide-which-key-indicator)
  "Hide the which-key indicator immediately when using the completing-read prompter."
  (which-key--hide-popup-ignore-command)
  (let ((embark-indicators
         (remq #'embark-which-key-indicator embark-indicators)))
    (apply orig-func args)))

(use-package marginalia
  :init
  (setopt marginalia-align 'center)
  (marginalia-mode))

(use-package which-key
  :diminish
  :init (which-key-mode +1))

(use-package clipetty
  :hook ((pass-mode-hook magit-status-mode-hook) . clipetty-mode)
  :autoload (clipetty--emit clipetty--osc)
  :init
  ;; Ensure the shell command is executed without Tramp, which gives
  ;; wrong SSH_TTY. https://github.com/spudlyo/clipetty/issues/35
  (define-advice clipetty--get-tmux-ssh-tty
      (:around (orig-fun &rest args) with-local-directory)
    (let ((default-directory user-emacs-directory))
      ;; (apply orig-fun args)
      ;; Check the Emacs Frame TTY Directly in Elisp.
      (terminal-name (frame-terminal))))

  ;; Fix local tmux (https://github.com/spudlyo/clipetty/issues/25):
  ;; bypass DCS wrapping so raw OSC 52 passes straight through.
  (define-advice clipetty--dcs-wrap
      (:around (orig-func string tmux term ssh-tty) fix)
    string)

  (defun my/with-clipetty-advice (orig-fun &rest args)
    "Execute ORIG-FUN with `clipetty-mode' temporarily enabled."
    (if (or (and (boundp 'clipetty-mode)
                 clipetty-mode)
            ;; excludes minibuffer because I usually don't want to copy on:
            ;; "M-x find-file" -> C-a -> C-k -> type the file path.
            (minibufferp)
            ;; ssh -> termux does not support clipetty
            (eq system-type 'android))
        (apply orig-fun args)
      ;; only enable clipetty-mode when there is a selected region.
      ;; (when (use-region-p) (clipetty-mode))
      (clipetty-mode 1)
      (unwind-protect
          (apply orig-fun args)
        (clipetty-mode 0))))

  ;; Enable clipetty for kill-ring-save (M-w) & kill-region (C-w).
  ;;
  ;; Not using clipetty-kill-ring-save because it does not work with
  ;; whole-line-or-region-mode.
  (advice-add 'kill-ring-save :around #'my/with-clipetty-advice)

  ;; Note (2025-03-09 Sun): trying to use only kill-ring-save.
  (advice-add 'kill-region :around #'my/with-clipetty-advice)

  (advice-add 'embark-copy-as-kill :around #'my/with-clipetty-advice)
  (advice-add 'magit-copy-buffer-revision :around #'my/with-clipetty-advice)
  (advice-add 'eww-copy-page-url :around #'my/with-clipetty-advice)

  (define-advice browse-url
      (:around (orig-fun &rest args) copy-url-if-terminal)
    (if (display-graphic-p)
        (apply orig-fun args)
      (let ((url (nth 0 args)))
        (message "Clipetty link: %s" url)
        (clipetty--emit (clipetty--osc url t))))))

(defun my/find-link-at-point()
  "Returns the link at point. Improved version of the `browse-url-at-point'."
  (or (thing-at-point 'url t)
      (get-text-property (point) 'shr-url)
      (and (derived-mode-p 'org-mode)
           (org-element-property :raw-link (org-element-context)))))

(defun my/browse-url-at-point ()
  "Browse the URL at point with special cases handling."
  (interactive)
  (unless (display-graphic-p)
    (when-let* ((url (my/find-link-at-point))
                ((string-prefix-p "http" url)))
      (browse-url url)
      t)))

(keymap-global-set "C-c C-o" #'my/browse-url-at-point)

;; Have `org-open-at-point' to try `my/browse-url-at-point' before
;; built-in function.
(with-eval-after-load "org"
  (add-hook 'org-open-at-point-functions #'my/browse-url-at-point))

(define-key key-translation-map (kbd "C-x ;") (kbd "C-x C-;")) ; comment-line
(define-key key-translation-map (kbd "C-c ,") (kbd "C-c C-,")) ; org-insert-structure-template

(define-advice xterm-paste
    (:before (&rest _args) delete-active-region)
  (when (use-region-p)
    (delete-active-region)))

(use-package xt-mouse
  :init (xterm-mouse-mode +1))

(set-display-table-slot standard-display-table 'vertical-border ?│)

;; Use clipetty--get-tmux-ssh-tty
(defun my/tmux-ssh-sock ()
  "Query tmux for its local SSH_AUTH_SOCK environment variable and return it.
Return nil if tmux is unable to locate the environment variable."
  (when-let* ((default-directory user-emacs-directory) ; ensure a valid directory
              (tmux-ssh-auth-sock
               (shell-command-to-string "tmux show-environment SSH_AUTH_SOCK")))
    (when (string-match "^SSH_AUTH_SOCK=\\([^\n]+\\)" tmux-ssh-auth-sock)
      (match-string 1 tmux-ssh-auth-sock))))

;; update SSH_AUTH_SOCK
(defun my/update-tmux-ssh-sock ()
  (interactive)
  (when-let* ((tmux-ssh-auth-sock (my/tmux-ssh-sock)))
    (setenv "SSH_AUTH_SOCK" tmux-ssh-auth-sock)))

;; Hook run before Git needs credentials.
(add-hook 'magit-credential-hook #'my/update-tmux-ssh-sock)

(use-package org
  :init
  ;; fix for "Invalid function: org-element-with-disabled-cache"
  ;; https://www.reddit.com/r/emacs/comments/1hayavx/invalid_function_orgelementwithdisabledcache/
  ;; [2026-01-16 Fri] fixed in v9.7+
  ;; [2026-07-05 Sun] not fixed.
  (setopt native-comp-jit-compilation-deny-list '(".*org-element.*"))

  :config
  ;; Note: WAIT(w) is an experimental state for short-term wait (~10
  ;; mins ~ few hours) within today so that I can switch to anther task
  ;; and come back later.
  (setopt org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "PROG(p)" "WAIT(w)" "|" "DONE(d)" "KILL(k)")
                              (sequence "ASK(a)" "|")))

  ;; Only auto-repeat tasks when marked as DONE, not KILL.
  (define-advice org-auto-repeat-maybe (:before-while (done-word) only-on-done)
    "Only repeat tasks when marked as DONE, not other done states like KILL."
    (equal done-word "DONE"))

  (setopt org-enforce-todo-dependencies t)

  ;; 4 priorities to model Eisenhower's matrix.
  ;; - [#A] means +important +urgent
  ;; - [#B] means +important -urgent
  ;; - [#C] means -important +urgent
  ;; - [#D] means -important -urgent
  (setopt org-priority-default 68
          org-priority-lowest 68))

(use-package org-attach
  :ensure org
  :after org :demand ; load with org
  :config
  (setopt org-attach-use-inheritance t))

;; Use timestamp as ID and attachment folder. See https://helpdeskheadesk.net/2022-03-13/
;; (setopt org-id-method 'ts)
;; (setopt org-attach-id-to-path-function-list
;;       '(org-attach-id-ts-folder-format
;;         org-attach-id-uuid-folder-format))
;; Shorten the Org timestamp ID
;; (setopt org-id-ts-format "%Y%m%dT%H%M%S")

(use-package org-habit
  :ensure org
  :after org :demand ; load with org
  :config
  (setopt org-habit-graph-column 80
        org-habit-preceding-days 14
        org-habit-following-days 0
        org-habit-show-all-today nil
        org-habit-show-habits-only-for-today nil))

(use-package org-clock
  :ensure org
  ;; Allows going to the clock entry from everywhere.
  :bind ("C-c C-x C-j" . org-clock-goto)
  :init
  (setopt org-log-done 'time)
  (setopt org-log-into-drawer t
        ;; Separates org-clock log from the default "LOGBOOK".
        org-clock-into-drawer "CLOCKING")
  ;; Interstitial Journaling: add note to CLOCK entry after clocking out
  ;; https://emacs.stackexchange.com/questions/37526/add-note-to-clock-entry-after-clocking-out
  (setopt org-log-note-clock-out t))

(defun my/org-sort ()
  "Sort entries to move DONE items to the bottom, then by priority (A, B, C, D)."
  (interactive)
  (org-sort-entries
   nil ; with-case
   ?f  ; sorting-type (functional)
   (lambda ()
     (let ((done-score (if (org-entry-is-done-p) "1" "0"))
           ;; Get priority string ("A", "B", etc.), or nil if unset.
           (priority (org-entry-get nil "PRIORITY")))
       (concat done-score "-" priority)))
   #'string<)
  (org-fold-hide-subtree)
  (org-show-entry)
  (org-show-children))

;; Archive to the same file under "* Archive"
;; Alternative: Archive to the same heading with `org-archive-to-archive-sibling' (C-c C-x A).
(setopt org-archive-location "::* Archive")

;; Include the file name into the path in refile target.
;; Also see https://github.com/minad/vertico?tab=readme-ov-file#org-refile
(setopt org-refile-use-outline-path 'file
      org-outline-path-complete-in-steps nil)
(setopt org-refile-targets `((nil :maxlevel . 2)))

;; Refile to the beginning of a file or entry.
(setopt org-reverse-note-order t)

;; Note: `my/org-reveal-keep-other' also advises `org-refile' :after below;
;; execution order depends on advice registration order.
(define-advice org-refile
    (:after (&rest args) my/bookmark-jump-org-refile-last-stored)
  (bookmark-jump "org-refile-last-stored"))

(with-eval-after-load "org"
  (defun my/org-random-heading ()
    "Jump to a random org heading in the current org file."
    (interactive)
    (goto-char (point-min))
    (let ((headings '()))
      (while (re-search-forward "^\\*+ " nil t)
        (push (point) headings))
      (when headings
        (goto-char (nth (random (length headings)) headings))
        (my/org-reveal))))

  (keymap-set org-mode-map "C-c r" #'my/org-random-heading))

(with-eval-after-load "org"
  (keymap-set org-mode-map "C-x n n" #'org-toggle-narrow-to-subtree))

(defun my/org-reveal(&optional hide-other-headings)
  "Show entry and children of the current org heading."
  (interactive)
  (when (derived-mode-p 'org-mode)
    ;; Note: 'org-cycle-*' and 'org-fold-*' below are not
    ;; available in Emacs 28 or below.
    (when (fboundp 'org-cycle-overview)
      (when hide-other-headings (org-cycle-overview))
      (org-fold-show-entry)
      (org-fold-show-children))
    ;; Passing '(4) (C-u): on each level of the hierarchy all siblings
    ;; are shown.
    (org-fold-reveal '(4))
    (recenter)))

(defun my/org-reveal-keep-other(&rest args)
  (my/org-reveal))

(defun my/org-reveal-hide-other(&rest args)
  (my/org-reveal t))

(advice-add 'org-agenda-goto :after #'my/org-reveal-hide-other)
(advice-add 'org-agenda-switch-to :after #'my/org-reveal-hide-other)
(advice-add 'org-clock-goto :after #'my/org-reveal-hide-other)

(advice-add 'org-refile :after #'my/org-reveal-keep-other)
(advice-add 'consult-line :after #'my/org-reveal-keep-other)
(advice-add 'consult-grep :after #'my/org-reveal-keep-other)
(advice-add 'consult-ripgrep :after #'my/org-reveal-keep-other)
(advice-add 'consult-org-heading :after #'my/org-reveal-keep-other)
(advice-add 'consult-org-agenda :after #'my/org-reveal-keep-other)

(setopt org-blank-before-new-entry '((heading . t) (plain-list-item . nil)))

(setopt org-insert-heading-respect-content t)

(with-eval-after-load "org"
  (setopt org-M-RET-may-split-line '((default . nil))))

(setopt org-list-allow-alphabetical t)

(use-package org-indent
  :diminish org-indent-mode
  :ensure org
  ;; Enable the `org-indent-mode' by default.
  :init (setopt org-startup-indented t))

;; Set #+STARTUP: fold by default.
(setopt org-startup-folded 'fold)

(with-eval-after-load "org"
  ;; Whether to display the inline image at startup.
  (setopt org-startup-with-inline-images nil)

  ;; Redisplay the inline image after org babel execute.
  ;; https://emacs.stackexchange.com/a/30539
  (add-hook 'org-babel-after-execute-hook 'org-redisplay-inline-images)

  ;; Display the image roughly match the org-tags-column.
  ;;
  ;; To customize the width, use "#+ATTR_ORG: :width <new_width>".
  (setopt org-image-actual-width 600))

(with-eval-after-load "org"
  ;; To enable preview on startup globally
  (setopt org-startup-with-latex-preview nil)

  ;; Slightly increase the size of the Latex fragment previews.
  (setopt org-format-latex-options (plist-put org-format-latex-options :scale 1.2)))

;; Put the generated image to an absolute directory.
;;
;; A side effect is that all latex images from this shared directory
;; might be copied during exporting.
;; e.g., ox-hugo (https://github.com/kaushalmodi/ox-hugo/issues/723)
;; (setopt org-preview-latex-image-directory
;;       (expand-file-name "preview/ltximg/" user-emacs-directory))

;; 2023-10-13: I prefer using M-x org-toggle-pretty-entities instead.
;; (setopt org-pretty-entities t)

(use-package ob
  :ensure org
  :autoload (org-babel-tangle-file)
  :config
  (org-babel-do-load-languages
   'org-babel-load-languages
   '((emacs-lisp . t)
     (shell . t)
     (python . t)
     ;; graph and diagram
     ;; (gnuplot . t) (ditaa . t) (dot . t)
     ))

  (setopt org-edit-src-content-indentation 0)

  ;; Remove trailing whitespace after tangling. Use lambda because defun might
  ;; not work when auto-tangle use a new process to tangle.
  (add-hook 'org-babel-post-tangle-hook
            (lambda ()
              (delete-trailing-whitespace)
              (save-buffer)))

  ;; Silent result by default. Append to override the default value.
  ;;
  ;; To override it in org file level:
  ;; #+PROPERTY: header-args:emacs-lisp :results replace :results {value|output}
  ;; Also see https://orgmode.org/manual/Using-Header-Arguments.html
  (add-to-list 'org-babel-default-header-args '(:results . "output") t)
  (add-to-list 'org-babel-default-header-args:emacs-lisp '(:results . "silent") t)
  ;; (add-to-list 'org-babel-default-header-args:python '(:results . "replace") t)

  ;; Ensure output directories are created for Org Babel code block results.
  (add-to-list 'org-babel-default-header-args '(:mkdirp . "yes") t)

  ;; Use python3.
  (setopt org-babel-python-command "python3")

  ;; Skip confirming Babel evaluation.
  ;; See https://orgmode.org/manual/Code-Evaluation-Security.html
  (setopt org-confirm-babel-evaluate nil))

(with-eval-after-load "ob"
  (add-to-list 'org-babel-default-header-args:emacs-lisp '(:lexical . "yes") t))

(use-package org-auto-tangle
  :config (setopt org-auto-tangle-default t))

;; Do not export with TOC, e.g., with org-md-export-as-markdown, org-ascii-export-as-ascii
; (setopt org-export-with-toc nil)
; (setopt org-html-validation-link nil)
; (setopt org-export-with-section-numbers nil)

(use-package ox-hugo
  :after ox :demand
  :config
  (add-to-list 'org-hugo-external-file-extensions-allowed-for-copying "webm"))

;; https://orgmode.org/worg/org-contrib/org-drill.html
(use-package org-drill
  :config
  ;; Do not save buffers automatically after drill sessions.
  (setopt org-drill-save-buffers-after-drill-sessions-p nil)
  ;; reduce from the default 30 to make it to become a habit.
  (setopt org-drill-maximum-items-per-session 10)

  ;; Show Google Translate result with the answers.
  (defun my/google-translate-org-heading()
    (interactive)
    (google-translate-translate
     google-translate-default-source-language
     google-translate-default-target-language
     (org-entry-get nil "ITEM")))
  (add-hook 'org-drill-display-answer-hook #'my/google-translate-org-heading)

  (define-advice org-drill
      (:before (&rest args) delete-other-windows)
    "Delete other windows during the org-drill session"
    (delete-other-windows))

  ;; fix the terminal issue: https://gitlab.com/phillord/org-drill/-/issues/44
  (define-advice org-drill-present-default-answer
      (:override (session reschedule-fn) fix-terminal)
    (prog1 (cond
            ((oref session drill-answer)
             (org-drill-with-replaced-entry-text
              (format "\nAnswer:\n\n  %s\n" (oref session drill-answer))
              (funcall reschedule-fn session)
              ))
            (t
             (org-drill-hide-subheadings-if 'org-drill-entry-p)
             (org-drill-unhide-clozed-text)
             (org-drill--show-latex-fragments)
             (ignore-errors
               (org-display-inline-images t))
             (org-cycle-hide-drawers 'all)
             (org-remove-latex-fragment-image-overlays)
             (save-excursion
               (org-mark-subtree)
               (let ((beg (region-beginning))
                     (end (region-end)))
                 (when (display-graphic-p)
                   (org--latex-preview-region beg end)))
               (deactivate-mark))
             (org-drill-with-hidden-cloze-hints
              (funcall reschedule-fn session)))))))

(use-package org-cliplink)

(use-package org-present)

;; (setopt org-element-use-cache nil)

(use-package google-translate
  :autoload (google-translate-translate)
  :bind
  ("C-c v" . google-translate-at-point)
  :init
  ;; Use "https". This should be the default value! Currently blocked in https://github.com/atykhonov/google-translate/pull/75
  (setopt google-translate-base-url "https://translate.google.com/translate_a/single")
  (setopt google-translate-listen-url "https://translate.google.com/translate_tts")

  (setopt google-translate-default-source-language "auto") ;; or "en"
  ;; Default target language (Traditional Chinese); adjust to your preference.
  (setopt google-translate-default-target-language "zh-TW")

  ;; (setopt google-translate-output-destination 'help)
  ;; Use `setq' instead of `setopt': upstream `google-translate-core-ui.el'
  ;; mistakenly declares `:type' as `(repeat (choice ...))' even though
  ;; `google-translate-translate' expects a single symbol.
  ;; Need to use "setq" to workaround an upstream bug.
  (setq google-translate-output-destination 'posframe))

(use-package nov
  :mode ("\\.epub\\'" . nov-mode)
  :config
  ;; (setopt nov-unzip-program (executable-find "bsdtar")
  ;;       nov-unzip-args '("-xC" directory "-f" filename))

  ;; nov-mode-map map <home> and <end> to beginning and end of the buffer.
  ;; Unset it so it is using the default beginning and end of the line.
  (keymap-unset nov-mode-map "<home>")
  (keymap-unset nov-mode-map "<end>"))

(use-package shr
  :config
  (setopt shr-max-width 80)
  (setopt shr-use-colors nil))

(use-package flyspell
  :diminish (flyspell-mode flyspell-prog-mode)
  :hook
  (text-mode-hook . flyspell-mode)
  (prog-mode-hook . flyspell-prog-mode)
  ;; :config
  ;; Removes the overlay properties which flyspell uses on incorrect words for mouse operations.
  ;; https://emacs.stackexchange.com/a/55708
  ;; (define-advice make-flyspell-overlay
  ;;     (:filter-return (overlay) make-flyspell-overlay-return-mouse-stuff)
  ;;   (overlay-put overlay 'help-echo nil)
  ;;   (overlay-put overlay 'keymap nil)
  ;;   (overlay-put overlay 'mouse-face nil))
  )

(use-package flyspell-correct
  :after flyspell
  :bind (:map flyspell-mode-map ("M-;" . flyspell-correct-wrapper)))

(setopt ispell-personal-dictionary
      (expand-file-name ".personal-dictionary.pws" user-emacs-directory))

(use-package auth-source
  :config
  ;; Then the same entry presents in both file, it uses .authinfo.nogit first.
  ;; (add-to-list 'auth-sources (expand-file-name ".authinfo" user-emacs-directory))
  ;; (add-to-list 'auth-sources (expand-file-name ".authinfo.gpg" user-emacs-directory))
  ;; (add-to-list 'auth-sources (expand-file-name ".authinfo.nogit" user-emacs-directory))
  (auth-source-pass-enable))

;; Redirects all pinentry queries to the caller, so Emacs can query passphrase
;; through the minibuffer, instead of external pinentry program, like Gnome
;; Keyring. e.g, this makes plstore (org-gcal) asks password in minibuffer.
(setopt epg-pinentry-mode 'loopback)

(defun my/gpg-unlock ()
  "Unlock the GPG key by signing a dummy string."
  (interactive)
  (let ((context (epg-make-context epa-protocol)))
    (epg-sign-string context "test"))
  (when (called-interactively-p 'interactive)
    (message "GPG key unlocked.")))

(defun my/gpg-lock ()
  "Lock the GPG key by reloading gpg-agent to clear cached passphrases."
  (interactive)
  (let ((exit-code (call-process "gpg-connect-agent" nil nil nil "reloadagent" "/bye")))
    (if (zerop exit-code)
        (message "GPG key locked.")
      (user-error "Failed to lock GPG key (gpg-connect-agent exited with %s)" exit-code))))

;; magit doesn't actually respect epg-pinentry-mode. It just calls the git binary,
;; which attempts to call pinentry-curses itself. This fails because it has no tty.
;; Therefore, we first attempt an epg signature to unlock the key from within emacs.
;; Then, gpg-agent will let magit sign the commit from the git binary :)
(define-advice magit-run-git-with-editor (:before (&rest _args) gpg-unlock)
  "Unlock the GPG key before running git if OpenPGP commit signing is enabled."
  (when (and (equal (shell-command-to-string "git config commit.gpgsign") "true\n")
             (member (string-trim (shell-command-to-string "git config gpg.format"))
                     '("" "openpgp")))
    (my/gpg-unlock)))

;; do not ask. just use `epa-file-encrypt-to'.
(setopt epa-file-select-keys 'silent)

(use-package pass)

(use-package magit
  :config
  (setopt magit-define-global-key-bindings 'recommended)

  ;; show word-granularity diff for current section.
  (setopt magit-diff-refine-hunk 'all)

  ;; Visit the worktree file in another window when called from a side window
  ;; (e.g. magit-status in the right side window) or with a prefix argument;
  ;; otherwise visit it in the same window.
  (define-advice magit-diff-visit-file
      (:override (&optional other-window) visit-file-worktree)
    (if (or other-window (my/get-window-side))
        (magit-diff-visit-worktree-file-other-window)
      (magit-diff-visit-worktree-file))
    (my/org-reveal)))

(use-package magit-diff-wrap
  :when my/core-emacs-dir
  :load-path (lambda ()
               (when my/core-emacs-dir
                 (list (expand-file-name "user-lisp/magit-diff-wrap" my/core-emacs-dir))))
  :hook (magit-status-mode-hook . magit-diff-wrap-mode))

;; this binds `magit-project-status' to `project-prefix-map' when
;; project.el is loaded.
(with-eval-after-load "project"
  (keymap-set project-prefix-map "m" #'magit-project-status)
  (add-to-list 'project-switch-commands
               '(magit-project-status "Magit") t))

(use-package vc
  :bind ("C-x v d" . vc-dir-root)
  :config
  (setopt vc-follow-symlinks t))

(use-package vc-hg
  :ensure emacs
  :config
  ;; chg can speed up vc-hg opertions dramatically in large repo.
  ;; e.g., diff-hl, vc-after-save on saving file, etc.
  (when (executable-find "chg") (setopt vc-hg-program "chg")))

(use-package diff-hl
  :hook (find-file-hook . diff-hl-mode)
  :config
  ;; Added in https://github.com/dgutov/diff-hl/pull/207
  (setopt diff-hl-update-async t)
  (diff-hl-flydiff-mode +1)

  ;; Do not distinguish HEAD and reference to halve latency.
  ;; See https://github.com/dgutov/diff-hl/commit/88ccf82fd1e84f814f8afe3c5f537e6011376cdd
  ;; (setopt diff-hl-highlight-reference-function nil)

  ;; Automatic diff-hl-margin-mode in terminal.
  ;; See https://github.com/dgutov/diff-hl/issues/155.
  (add-hook 'diff-hl-mode-on-hook
            (lambda ()
              (unless (display-graphic-p)
                ;; [2025-10-08 Wed] Seem that new version from melpa does not need this.
                (diff-hl-margin-local-mode)

                ;; (diff-hl-margin-local-mode set the diff-hl-highlight-reference-function)
                ;; (setq-local diff-hl-highlight-reference-function nil)
                )))

  ;; Workaround for https://github.com/dgutov/diff-hl/issues/271
  (defun my/diff-hl-clear-temp-files ()
    "Clear the diff-hl temp files."
    (interactive)
    (dolist (file (directory-files diff-hl-temporary-directory))
      (when (string-match "buffer-content-" file)
        (delete-file (expand-file-name file diff-hl-temporary-directory)))))

  (with-eval-after-load "magit"
    (add-hook 'magit-pre-refresh-hook #'diff-hl-magit-pre-refresh)
    (add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)))

(use-package ediff
  :ensure emacs
  :config
  (setopt ediff-split-window-function 'split-window-horizontally)
  (setopt ediff-keep-variants nil)
  ;; Puts the control panel int same frame as the diff windows while in GUI.
  (setopt ediff-window-setup-function	'ediff-setup-windows-plain))

(use-package ediff-init
  :ensure emacs
  :after ediff :demand ; load with ediff
  :config
  (add-hook 'ediff-prepare-buffer-hook #'org-fold-show-all))

(use-package project
  :autoload (project--read-file-absolute)
  :config
  ;; Use the entire "project-prefix-map" in "project-switch-project".
  (setopt project-switch-use-entire-map nil)

  (add-hook 'kill-emacs-hook #'project-forget-zombie-projects))

(defvar my/known-project-roots nil
  "List of project root directories searched by `my/project-find-file-in-known-projects'.")

(defun my/project-all-project-files ()
  "Get a list of all files in all known projects."
  (cl-mapcan
   (lambda (project)
     (let ((dir (expand-file-name project)))
       (when (file-directory-p dir)
         (when-let* ((pr (project-current nil dir)))
           (mapcar (lambda (file)
                     (expand-file-name file dir))
                   (project-files pr))))))
   my/known-project-roots))

(defun my/project-find-file-in-known-projects ()
  "Find a file across all known projects using Consult."
  (interactive)
  (let* ((all-files (my/project-all-project-files))
         (selected-file
          (consult--read
           all-files
           :prompt "Find file in known projects: "
           :category 'file
           :sort t
           :require-match t
           :state (consult--file-preview))))
    (when (and selected-file (not (string-empty-p selected-file)))
      (find-file selected-file))))

(keymap-set project-prefix-map "a" #'my/project-find-file-in-known-projects)

;; Use my/known-project-roots for magit-list-repositories
(with-eval-after-load "magit"
  (setopt magit-repository-directories
        (mapcar (lambda (root) `(,root . 0)) my/known-project-roots)))

(defun my/consult-ripgrep-current-project ()
  "Full text search with ripgrep in current project"
  (interactive)
  (consult-ripgrep (if (project-current)
                       (project-root (project-current))
                     default-directory)
                   ""))

(keymap-set project-prefix-map "g" #'my/consult-ripgrep-current-project)

(setopt compilation-scroll-output t)

(use-package corfu
  ;; Enable Corfu only for certain modes. See also `global-corfu-modes'.
  :hook ((prog-mode-hook eshell-mode-hook comint-mode-hook) . corfu-mode)
  :config
  (setopt corfu-auto t)
  (setopt corfu-quit-no-match t)

  ;; enable orderless style completion
  (setopt corfu-quit-at-boundary nil))

(use-package corfu-terminal
  :if (and (not (display-graphic-p)) (<= emacs-major-version 30))
  :after corfu
  :config (corfu-terminal-mode +1))

(use-package eglot
  ;; Use Microsoft's pyright as the LSP
  ;; - On Arch: pacman -S pyright
  ;; - Or uv/pip: uv pip install pyright
  ;; create pyrightconfig.json with `{"venvPath": ".", "venv": ".venv"}`
  :hook ((python-mode-hook go-mode-hook nix-mode-hook rust-mode-hook rust-ts-mode-hook) . eglot-ensure)
  :bind
  (:map eglot-mode-map
        ("M-l r" . eglot-rename)
        ("M-l TAB" . eglot-format)
        ("M-RET" . eglot-code-actions)
        ("M-l h" . eglot-inlay-hints-mode))
  :config
  ;; The default "💡" has 2 char width and exceeds the terminal's margin when
  ;; used with diff-hl. Change it to a thinner "✓".
  (setopt eglot-code-action-indicator "✓")

  ;; (set-face-attribute 'eglot-code-action-indicator-face nil
  ;;                     :foreground "white"
  ;;                     :weight 'bold
  ;;                     :underline nil)
  )

(use-package xref
  :config (keymap-set xref--xref-buffer-mode-map "TAB" #'xref-goto-xref))

(add-hook 'after-save-hook
          'executable-make-buffer-file-executable-if-script-p)

(use-package arduino-mode)

(use-package bazel
  :mode ("\\.bazelrc\\'" . bazelrc-mode))

(use-package caddyfile-mode
  :mode (("Caddyfile\\'" . caddyfile-mode))
  :config
  (defun my/caddyfile-mode-style ()
    (setopt tab-width 2))
  (add-hook 'caddyfile-mode-hook #'my/caddyfile-mode-style))

(use-package cc-mode
  :bind (:map c++-mode-map
              ("C-c C-h" . ff-find-other-file)
              ("C-c h" . ff-find-other-file-other-window))
  :config
  ;; do not override the open link (c-set-offset)
  (keymap-unset c++-mode-map "C-c C-o"))

(use-package elf-mode
  :magic ("ELF" . elf-mode))

(use-package go-mode)

;; For gradle config files
(use-package groovy-mode)

(use-package js
  :ensure emacs
  :mode ("\\.jsonc\\'" . js-json-mode)
  :config
  (setopt js-indent-level 2))

(use-package jinja2-mode
  :mode ((".jinja\\'" . jinja2-mode)))

(use-package kotlin-mode
  :pin melpa
  :config
  ;; To run it in terminal: `kotlinc -Xrepl`.
  (setopt kotlin-args-repl '("-Xrepl"))

  ;; (setopt kotlin-tab-width 2)
  ;; (setopt kotlin-mode-parenthesized-expression-offset 2)
  )

(when (>= emacs-major-version 31)
  (use-package markdown-ts-mode
    :mode ("\\.md\\'" . markdown-ts-mode)))

(when (< emacs-major-version 31)
  (use-package markdown-mode
    :bind
    (:map markdown-mode-map
          ("M-<left>" . markdown-promote)
          ("M-<right>" . markdown-demote)
          ("M-S-<left>" . markdown-promote-subtree)
          ("M-S-<right>" . markdown-demote-subtree))))

(use-package markdown-indent-mode
  ;; :load-path "~/.emacs.d/user-lisp/markdown-indent-mode"
  ;; :vc (:url "https://github.com/whhone/markdown-indent-mode.git" :branch "main")
  :hook ((markdown-mode-hook markdown-ts-mode-hook) . markdown-indent-mode))

(use-package nix-mode)
(use-package nixos-options)

(use-package protobuf-mode)

(use-package python
  :config
  (setopt python-indent-guess-indent-offset nil)
  (setopt python-indent-offset 4))

(use-package uv-mode
  :hook (python-mode-hook . uv-mode-auto-activate-hook)
  :config
  (keymap-unset uv-mode-map "C-c C-s") ; uv-mode-set. It breaks org-schedule
  (keymap-unset uv-mode-map "C-c C-u"))

(use-package rust-mode)

(use-package ssh-config-mode)

(use-package swift-mode)

(use-package systemd)

(use-package terraform-mode)

(use-package tmux-mode)

(use-package web-mode
  :mode ("\\.html\\'" . web-mode)
  :config
  ;; TODO: Use .dir.local because not all .html are go template
  (setopt web-mode-engines-alist
        '(("go" . "\\.html\\'"))))

(use-package yaml-mode)

(use-package autoinsert
  :demand t
  :config
  (when my/core-emacs-dir
    ;; requires under the "competitive" directory.
    (define-auto-insert "competitive/.*\\.cpp"
      (expand-file-name "auto-insert/competitive.cpp" my/core-emacs-dir)))

  (auto-insert-mode))

;; Uncomment to enable eglot for c++ mode.
;; (add-hook 'c++-mode-hook #'eglot-ensure)

(defun my/compile-and-run ()
  (interactive)
  ;; Guard against non-file C++ buffers and quote paths for spaces.
  (if (and (derived-mode-p 'c++-mode) (buffer-file-name))
      (let* ((src (file-name-nondirectory (buffer-file-name)))
             (exe (expand-file-name (file-name-sans-extension src)
                                    temporary-file-directory))
             (input (expand-file-name "input.txt" temporary-file-directory)))
        (compile
         (string-join
          (list "g++" "-std=c++17" "-O2" "-Wall" "-Wno-sign-compare"
                (shell-quote-argument src) "-o" (shell-quote-argument exe)
                "&&" "time" (shell-quote-argument exe)
                "<" (shell-quote-argument input))
          " ")))
    (recompile)))

(keymap-global-set "<f12>" #'my/compile-and-run)

(use-package gptel-context
  :ensure gptel
  :bind ("C-c l c" . gptel-context-add))

(use-package gptel-transient
  :ensure gptel
  :bind ("C-c l s" . gptel--preset))

(use-package gptel
  :bind
  ("C-c l l" . gptel)
  ("C-c l r" . gptel-rewrite)
  ("C-c l m" . gptel-menu)
  ("C-c l t" . gptel-tools)
  :config
  (require 'gptel-gemini)
  (require 'gptel-anthropic)
  (require 'gptel-openai-extras)

  (defun my/gptel-api-key (host)
    "Return a function that lazily retrieves the API key for HOST from auth-source."
    (lambda () (auth-source-pick-first-password :host host)))

  ;; default
  (setopt gptel-model 'gemini-flash-latest)
  (setopt gptel-backend (gptel-make-gemini "Gemini"
                          :stream t
                          :key (my/gptel-api-key "gemini")
                          ;; Use `:json-false' so the JSON serializer emits boolean `false' instead of the string "false".
                          :request-params '( :tools [(:google_search ())]
                                             :generationConfig (:thinkingConfig (:includeThoughts :json-false)))))
  (setopt gptel-cache t)

  (defun my/gptel-coding-directive ()
    (format "You are an expert coding assistant living in Emacs working on a project rooted in the current directory '%s'. Your role is to provide high-quality code solutions, refactorings, and explanations."
            default-directory))

  (gptel-make-anthropic "Claude"
    :stream t
    :key (my/gptel-api-key "anthropic"))

  (gptel-make-xai "xAI"
    :stream t
    :key (my/gptel-api-key "x.ai"))

  (gptel-make-preset 'default
    :description "A preset for default."
    :system 'default
    :tools '())

  (gptel-make-preset 'coding
    :description "A preset optimized for coding tasks."
    :system #'my/gptel-coding-directive
    :tools '("list_directory" "read_file" "write_file" "replace"
             "run_shell_command"
             "get_function_help"))

  (gptel-make-preset 'claude-coding
    :description "Claude Sonnet 4.5. A preset optimized for coding tasks."
    :backend "Claude"
    :model 'claude-sonnet-4-5-20250929
    :parents '(coding))

  (gptel-make-preset 'grok-coding
    :description "Grok Code Fast 1."
    :backend "xAI"
    :model 'grok-code-fast-1
    :parents '(coding))

  (gptel-make-preset 'gemini-pro-coding
    :description "Gemini Pro. A preset optimized for coding tasks."
    :backend "Gemini"
    :model 'gemini-pro-latest
    :parents '(coding))

  (gptel-make-preset 'gemini-flash-coding
    :description "Gemini flash for general tasks."
    :backend "Gemini"
    :model 'gemini-flash-latest
    :parents '(coding))

  (gptel-make-preset 'gemini-flash
    :description "Gemini flash for general tasks."
    :backend "Gemini"
    :model 'gemini-flash-latest
    :parents '(default))

  (gptel-make-preset 'gemini-pro
    :description "Gemini pro for general tasks."
    :backend "Gemini"
    :model 'gemini-pro-latest
    :parents '(default))

  (gptel-make-preset 'gpt-4o
    :description "Chat GPT 4o for general tasks."
    :backend gptel--openai
    :model 'gpt-4o
    :parents '(default))

  (setopt gptel-default-mode 'org-mode)
  (setopt gptel-include-reasoning nil) ;; cleaner response
  (setopt gptel-prompt-prefix-alist '((org-mode . "* ")))
  (setopt gptel-log-level 'info)


  (defun my/gptel-custom-faces (&rest _)
    (modus-themes-with-colors
      (custom-set-faces
       ;; Make gptel highlight more visible.
       `(gptel-rewrite-highlight-face ((,c :background ,bg-green-nuanced))))))
  (my/gptel-custom-faces)
  (add-hook 'modus-themes-after-load-theme-hook #'my/gptel-custom-faces))

(setopt tramp-ssh-controlmaster-options
      (concat "-o ControlPath=~/.ssh/control-%%r@%%h:%%p "
              "-o ControlMaster=auto "
              "-o ControlPersist=yes"))

(setopt tramp-verbose 2)

(defun my/sudo-find-file (file-name)
  "Like find file, but opens the file as root."
  (interactive
   (list (read-file-name "Sudo Find File: " "/etc/")))
  (let ((tramp-file-name
         (if (string-prefix-p "/sudo:" file-name)
             file-name
           (concat "/sudo::" (expand-file-name file-name)))))
    (find-file tramp-file-name)))

;; Allow root-owned auto-save, backup or lock files in "/tmp".
(setopt tramp-allow-unsafe-temporary-files t)

(use-package term
  :config
  ;; Use line mode by default.
  (define-advice ansi-term
      (:after (&rest args) line-mode)
    (term-line-mode))
  (define-advice term
      (:after (&rest args) line-mode)
    (term-line-mode))

  (define-advice term-handle-exit
      (:after (&rest args) kill-buffer)
    (kill-buffer (current-buffer))))

(use-package eshell
  :bind ("C-c t" . eshell)
  :config
  ;; Pre-calculate the static "user @host" part once.
  ;; This string is then "captured" by the lambda below.
  (let ((user-host-prefix (concat
                           (propertize (user-login-name) 'face 'eshell-ls-missing)
                           (propertize (format " @%s" (system-name))
                                       'face '(:weight bold :inherit eshell-prompt)))))
    (setopt eshell-prompt-function
          (lambda ()
            (concat
             "\n"
             user-host-prefix  ; Use the pre-calculated string
             (propertize (format " %s" (abbreviate-file-name (eshell/pwd)))
                         'face 'eshell-ls-directory)
             (unless (eshell-exit-success-p)
               (propertize (format " [%d]" eshell-last-command-status) 'face 'error))
             "\n> "))))

  ;; Important: match the actual prompt character so Eshell knows where input begins.
  (setopt eshell-prompt-regexp "^> "))

(use-package proced
  :config
  (setopt proced-enable-color-flag t)
  (setopt proced-auto-update-flag 'visible))

(defun my/is-guix-p ()
  (file-exists-p "/gnu/store/"))

(when (my/is-guix-p)
  (use-package guix)
  (use-package geiser-guile))

(when (eq system-type 'darwin)
  ;; MacOS put the menu-bar in the top bar which already using the space.
  (when (display-graphic-p) (menu-bar-mode 1))

  ;; Use "command" as the "meta" key
  (setopt mac-command-modifier 'meta)

  (keymap-global-set "<home>" #'move-beginning-of-line)
  (keymap-global-set "<end>" #'move-end-of-line)

  ;; MacOS uses Command+Control+f to toggle fullscreen. Also make it
  ;; work with Emacs.
  (keymap-global-set "C-M-f" #'toggle-frame-fullscreen)

  ;; Avoid "ls does not support --dired" with BSD ls on macOS.
  ;; Prefer GNU gls (e.g. Homebrew coreutils) when installed; otherwise
  ;; only enable --dired if `insert-directory-program' supports it.
  (with-eval-after-load 'dired
    (if-let* ((gls (executable-find "gls")))
        (setopt insert-directory-program gls
                dired-use-ls-dired t)
      (setopt dired-use-ls-dired
              (zerop (call-process insert-directory-program
                                   nil nil nil "--dired" "/dev/null"))))))

;; nix-darwin's GUI Emacs
(when (and (eq system-type 'darwin)
           (display-graphic-p))
  (let ((emacsclient (format "/etc/profiles/per-user/%s/bin/emacsclient" (user-login-name))))
    (when (file-exists-p emacsclient)
      (setq with-editor-emacsclient-executable emacsclient))))

(use-package rime
  :init (setopt default-input-method "rime")
  :config
  (when my/core-emacs-dir
    (setopt rime-user-data-dir (expand-file-name "rime/" my/core-emacs-dir)))

  ;; For GNU Guix Home
  (when (file-exists-p (expand-file-name "~/.guix-home/profile"))
    (let ((guix-profile (expand-file-name "~/.guix-home/profile")))
      (setopt rime-emacs-module-header-root (expand-file-name "include" guix-profile))
      (setopt rime-librime-root guix-profile)
      (setopt rime-share-data-dir (expand-file-name "share/rime-data" guix-profile))))

  ;; For NixOS, it requires "environment.pathsToLink = [ "/include" "/lib" "/share/rime-data" ];".
  (when (file-exists-p "/run/current-system/sw")
    (setopt rime-emacs-module-header-root "/run/current-system/sw/include")
    (setopt rime-librime-root "/run/current-system/sw")
    (setopt rime-share-data-dir "/run/current-system/sw/share/rime-data"))

  ;; For nix-darwin + Home Manager.
  ;; Add "/share/rime-data" to `environment.pathsToLink' so
  ;; `/etc/profiles/per-user/<user>/share/rime-data' is linked directly;
  ;; otherwise fall back to resolving it from `home-manager-path'.
  (when (eq system-type 'darwin)
    (let ((nix-profile (format "/etc/profiles/per-user/%s" (user-login-name))))
      (when (file-directory-p nix-profile)
        (setopt rime-emacs-module-header-root (expand-file-name "include" nix-profile))
        (setopt rime-librime-root nix-profile)
        (let* ((profile-data-dir (expand-file-name "share/rime-data" nix-profile))
               (librime-target (file-symlink-p (expand-file-name "lib/librime.dylib" nix-profile)))
               (hm-data-dir (and librime-target
                                 (expand-file-name "../share/rime-data"
                                                   (file-name-directory librime-target)))))
          (cond
           ((file-directory-p profile-data-dir)
            (setopt rime-share-data-dir profile-data-dir))
           ((and hm-data-dir (file-directory-p hm-data-dir))
            (setopt rime-share-data-dir hm-data-dir)))))))

  ;; Set the root for emacs module ("emacs-module.h")
  ;; (setopt rime-emacs-module-header-root "/opt/homebrew/opt/emacs-head@29/include/")
  ;; (setopt rime-emacs-module-header-root "/Applications/Emacs.app/Contents/Resources/include")

  ;; Set the root for librime ("rime-api.h").
  ;; See https://github.com/DogLooksGood/emacs-rime/blob/master/INSTALLATION.org
  ;; 1. need to download a zip of rime for osx
  ;; 2. unzip it to ~/.emacs.d/librime/dist
  ;; (setopt rime-librime-root (expand-file-name "librime/dist" user-emacs-directory))

  (when (eq system-type 'berkeley-unix)
    ;; https://github.com/DogLooksGood/emacs-rime/issues/224
    ;; 1. fix gmake
    ;; 2. set "CC = /usr/bin/cc" in Makefile

    (setopt rime-emacs-module-header-root "/usr/local/include/")
    ;; pkg install zh-librime
    (setopt rime-librime-root "/usr/local"))

  ;; 'posframe provides the best UI (candidates right below the
  ;; cursor) but could be slow in large org file. 'sidewindow is fast
  ;; in all kinds of buffers but the candidates are too far from
  ;; the cursor.
  (setopt rime-show-candidate 'posframe
          rime-posframe-style 'vertical)

  ;; (setopt rime-show-candidate 'sidewindow
  ;;       rime-sidewindow-side 'bottom
  ;;       rime-sidewindow-style 'vertical)

  ;; Workaround for the librime crash when exiting Emacs.
  (add-hook 'kill-emacs-hook #'rime-lib-finalize))

(setopt word-wrap-by-category t)

(use-package package-activate
  :if (>= emacs-major-version 31)
  :ensure emacs
  :init
  ;; auto suggest packages
  (package-autosuggest-mode)

  (setopt minibuffer-visible-completions t)

  (setopt mode-line-compact 'long))

(use-package speedbar
  :if (>= emacs-major-version 31)
  :config
  ;; open the speedbar in a window.
  (setopt speedbar-prefer-window t))

;; Note: these variables are unguarded here (harmless on older Emacs versions).
;; Automatically prompt to download and compile missing grammars
(setopt treesit-auto-install-grammar 'ask)

;; Automatically prefer tree-sitter major modes (e.g. rust-ts-mode, yaml-ts-mode)
(setopt treesit-enabled-modes t)

(when (boundp 'multiple-terminals-merge-keyboards)
  (setopt multiple-terminals-merge-keyboards t))

(setopt shell-command-prompt-show-cwd t)

;; not available in Emacs 30 or before
;; (vc-auto-revert-mode 1)

(setq-default bidi-display-reordering 'left-to-right
              bidi-paragraph-direction 'left-to-right)
(setq bidi-inhibit-bpa t)

(setq redisplay-skip-fontification-on-input t)

(setq read-process-output-max (* 4 1024 1024)) ; 4MB

(setq help-window-select t)
