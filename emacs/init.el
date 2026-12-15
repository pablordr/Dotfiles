;;; init.el -*- lexical-binding: t -*-

;; Terminal-only configuration (emacs -nw / emacsclient -t). Meta comes from
;; the terminal, not from Emacs.

;; Custom writes go to custom.el, outside the repo.
(setq custom-file (locate-user-emacs-file "custom.el"))
(load custom-file 'noerror 'nomessage)

;;; Network

;; Refuse TLS connections whose certificate can't be verified (url.el, eww),
;; instead of only warning.
(setq gnutls-verify-error t
      network-security-level 'high)

;;; Editing

;; Built-in fido with a vertical candidate list; enabled when idle so icomplete
;; (~6 ms) loads after startup.
(run-with-idle-timer 0.5 nil #'fido-vertical-mode 1)
;; No "1/106" match counter before the prompt.
(setq icomplete-matches-format nil)

;; Unselected candidates in gray so the selected one (white, see the theme)
;; stands out. icomplete has no face for them, so this one goes underneath
;; every face icomplete already applies (selected, matched part, annotations).
(defface my/icomplete-unselected '((t :foreground "gray65"))
  "Face for the candidates other than the selected one.")

(defun my/icomplete-dim-candidates (text)
  "Put `my/icomplete-unselected' under the faces already in TEXT."
  (when (stringp text)
    (add-face-text-property 0 (length text) 'my/icomplete-unselected 'append text))
  text)

(advice-add 'icomplete-completions :filter-return #'my/icomplete-dim-candidates)

;; Org: show only the last star of a heading ("**" looks like " *").
(setq org-hide-leading-stars t)

;; Org only draws the hidden stars in the background color, which can't work
;; when the terminal decides the background. Show them as spaces instead; the
;; file keeps its stars.
(defun my/org-blank-leading-stars ()
  "Display all but the last star of each heading as blank space."
  (setq-local font-lock-extra-managed-props
              (cons 'display font-lock-extra-managed-props))
  (font-lock-add-keywords
   nil
   '(("^\\(\\*+\\)\\*[ \t]"
      (1 (list 'face 'org-hide
               'display `(space :width ,(- (match-end 1) (match-beginning 1))))
         t)))
   'append))
(add-hook 'org-mode-hook #'my/org-blank-leading-stars)

;; Headline states, cycled with C-c C-t (or S-<right>/S-<left>). Set here rather
;; than in a theme, so the colors are the same in all of them.
(setq org-todo-keywords '((sequence "TODO" "DOIN" "WAIT" "|" "DONE"))
      org-todo-keyword-faces '(("TODO" . (:foreground "#e5484d" :weight bold))
                               ("DOIN" . (:foreground "#ffa033" :weight bold))
                               ("WAIT" . (:foreground "#8a8a8a" :weight bold))
                               ("DONE" . (:foreground "#5fb35f" :weight bold))))

;; Show states as [TODO]. Display only: the file keeps the plain keyword, which
;; is what Org and other tools expect. `display' is already managed by font-lock
;; (see `my/org-blank-leading-stars').
(defun my/org-bracket-states ()
  "Display the state of each headline between brackets."
  (font-lock-add-keywords
   nil
   `((,(format org-heading-keyword-regexp-format org-todo-regexp)
      (2 (list 'face nil 'display (concat "[" (match-string-no-properties 2) "]")))))
   'append))
(add-hook 'org-mode-hook #'my/org-bracket-states)

;; M-S-<up>/<down> drags a single line, which on a folded headline leaves its
;; contents ("...") behind, under another headline. Move the whole subtree there,
;; as M-<up>/<down> does; elsewhere they still drag the line.
(defun my/org-shiftmeta-move-subtree-up ()
  "On a headline, move its subtree up and return non-nil."
  (when (org-at-heading-p) (org-metaup) t))
(defun my/org-shiftmeta-move-subtree-down ()
  "On a headline, move its subtree down and return non-nil."
  (when (org-at-heading-p) (org-metadown) t))
(add-hook 'org-shiftmetaup-hook #'my/org-shiftmeta-move-subtree-up)
(add-hook 'org-shiftmetadown-hook #'my/org-shiftmeta-move-subtree-down)

;; Org 9.8.7 bug: halfway through a move it takes folded headlines for broken
;; ones and unfolds them after the command. Skip that check while moving.
(defvar org-fold-core--ignore-fragility-checks)
(defun my/org-move-subtree-keep-folds (orig &rest args)
  "Call ORIG with ARGS without Org unfolding the headlines involved."
  (let ((org-fold-core--ignore-fragility-checks t))
    (apply orig args)))
(with-eval-after-load 'org
  (advice-add 'org-move-subtree-down :around #'my/org-move-subtree-keep-folds))

;; `org-indent-mode' indents headings with stars of its own; blank those too.
(defun my/org-indent-blank-stars (orig level indentation &optional heading)
  "Call ORIG with LEVEL, INDENTATION and HEADING, then blank its prefix stars."
  (let ((pos (line-beginning-position)))
    (prog1 (funcall orig level indentation heading)
      (when (and heading (not (eq heading 'inlinetask)))
        (dolist (prop '(line-prefix wrap-prefix))
          (let ((prefix (get-text-property pos prop)))
            (when (stringp prefix)
              (put-text-property pos (point) prop
                                 (subst-char-in-string ?* ?\s prefix)))))))))
(with-eval-after-load 'org-indent
  (advice-add 'org-indent-set-line-properties :around #'my/org-indent-blank-stars))

;; Wrap lines automatically while typing in text buffers (text-mode and modes
;; built on it, such as org-mode), at `fill-column' (70 by default).
(add-hook 'text-mode-hook #'turn-on-auto-fill)

;; Line numbers in code buffers (prog-mode and every mode built on it).
(add-hook 'prog-mode-hook #'display-line-numbers-mode)

;; Start in dired on ~/Developer only when no command-line arguments remain.
;; `command-line-args-left' is not populated until after init.el is loaded.
(setq initial-buffer-choice (unless (cdr command-line-args) "~/Box/Dev/"))
;; macOS ls has no --dired.
(setq dired-use-ls-dired nil)

;; The repo: init.el is a symlink into it.
(defconst my/config-directory (file-name-directory (file-truename user-init-file)))

;; Theme, from the repo's themes/. Hex colors need a 24-bit terminal: Emacs
;; uses them when COLORTERM=truecolor (Ghostty sets it), else approximates.
(add-to-list 'custom-theme-load-path (expand-file-name "themes" my/config-directory))
;; Emacs stacks themes: claude-dark sets no background, so claude-light's ivory
;; would stay behind its near-white text. Make a newly loaded theme replace the
;; others, and take light or dark from its name, as the terminal may not say; it
;; decides the default colors of everything the theme leaves out.
(defun my/load-theme-alone (theme &optional _no-confirm no-enable)
  "After loading THEME, disable the other themes, unless NO-ENABLE."
  (unless no-enable
    (dolist (other (remq theme custom-enabled-themes))
      (disable-theme other))
    (let ((name (symbol-name theme)))
      (setq frame-background-mode (cond ((string-suffix-p "-dark" name) 'dark)
                                        ((string-suffix-p "-light" name) 'light))))
    (mapc #'frame-set-background-mode (frame-list))))
(advice-add 'load-theme :after #'my/load-theme-alone)
(load-theme 'claude-light t)

(defun lights ()
  "Switch between the claude-light and claude-dark themes."
  (interactive)
  (load-theme (if (custom-theme-enabled-p 'claude-light) 'claude-dark 'claude-light) t))

;; Keep #auto-save# and backup~ files out of project folders.
(let ((auto-save-dir (locate-user-emacs-file "auto-save/")))
  (make-directory auto-save-dir t)
  (setq auto-save-file-name-transforms `((".*" ,auto-save-dir t))
        backup-directory-alist `(("." . ,(locate-user-emacs-file "backups/")))))

;;; Terminal

;; Mouse: clicks, drags, wheel scrolling and window resizing in the terminal.
;; Hold Shift (Ghostty) to bypass Emacs and use the terminal's own selection.
(xterm-mouse-mode 1)
(setq mouse-wheel-scroll-amount '(3 ((shift) . 1))
      mouse-wheel-progressive-speed nil
      mouse-wheel-tilt-scroll t             ; sideways, where lines don't wrap
      mouse-drag-and-drop-region t)         ; drag selected text to move it
;; Not on by default in a terminal: without it the wheel does nothing.
(mouse-wheel-mode 1)
;; Right click opens a menu for what's under the pointer (cut, copy, paste...).
(context-menu-mode 1)
;; Releasing the right button must not choose the item under the pointer: a
;; plain right click would run the first one, Undo. Choose with a left click.
(keymap-set tty-menu-navigation-map "<mouse-3>" #'tty-menu-ignore)
(keymap-set tty-menu-navigation-map "<drag-mouse-3>" #'tty-menu-ignore)
;; Middle click pastes the clipboard where you click.
(keymap-global-set "<mouse-2>" #'mouse-yank-at-click)

;; Share the kill ring with the macOS clipboard (terminal Emacs has no direct
;; access to it), through pbcopy/pbpaste.
(when (and (executable-find "pbcopy") (executable-find "pbpaste"))
  (defun my/clipboard-copy (text)
    "Put TEXT on the macOS clipboard."
    (let ((process-connection-type nil))
      (let ((proc (start-process "pbcopy" nil "pbcopy")))
        (process-send-string proc text)
        (process-send-eof proc))))

  (defun my/clipboard-paste ()
    "Return the macOS clipboard, or nil if it holds what Emacs last copied."
    (let ((text (shell-command-to-string "pbpaste")))
      (unless (or (string-empty-p text)
                  (equal text (car kill-ring)))
        text)))

  (setq interprogram-cut-function #'my/clipboard-copy
        interprogram-paste-function #'my/clipboard-paste))

;; A continuous line between side-by-side windows instead of "|".
(set-display-table-slot standard-display-table 'vertical-border ?│)

;; Terminals have no fringe: keep a blank column at the left edge of every
;; window instead, so text doesn't touch the border.
(setq-default left-margin-width 1)
;; Windows read the margin when a buffer is put in them, so the ones already
;; on screen at startup (e.g. *scratch*) need it applied once.
(add-hook 'window-setup-hook
          (lambda ()
            (dolist (window (window-list nil 'no-mini))
              (set-window-margins window left-margin-width right-margin-width))))

;; No bell, and y/n instead of yes/no.
(setq ring-bell-function 'ignore
      use-short-answers t)

;; Highlight matching parens and auto-indent (both on by default; explicit here).
(show-paren-mode 1)
(electric-indent-mode 1)
;; Auto-close brackets/quotes; enabled when idle so elec-pair loads after startup.
(run-with-idle-timer 0.5 nil #'electric-pair-mode 1)

;;; Shell

;; The prompt can't be deleted with backspace; typing jumps back to the prompt;
;; `exit' kills the buffer.
(setq comint-prompt-read-only t
      comint-scroll-to-bottom-on-input t
      shell-kill-buffer-on-exit t)

;; Programs run from Emacs print instead of paging (less can't run in a shell buffer).
(setenv "PAGER" "cat")

(setq comint-buffer-maximum-size 10000)

(defun my/shell-quit-windows-on-exit ()
  "After the shell process exits, close the windows that were opened for it."
  (unless (process-live-p (get-buffer-process (current-buffer)))
    (dolist (win (get-buffer-window-list nil nil t))
      (quit-restore-window win))))

(defun my/shell-mode-setup ()
  ;; Keep shell buffers at most 10000 lines. Added buffer-locally so comint's
  ;; default output filters (colors, password prompts) are kept.
  (add-hook 'comint-output-filter-functions #'comint-truncate-buffer nil t)
  (add-hook 'kill-buffer-hook #'my/shell-quit-windows-on-exit nil t))

(add-hook 'shell-mode-hook #'my/shell-mode-setup)

;; Open shells in a split below the current window (or reuse a visible one).
(add-to-list 'display-buffer-alist
             '("\\*shell\\*"
               (display-buffer-reuse-window display-buffer-below-selected)
               (window-height . 0.33)))

(keymap-global-set "C-c s" #'shell)

;;; Writing

;; Own libraries, from the repo's lisp/.
(add-to-list 'load-path (expand-file-name "lisp" my/config-directory))

;; Centered 80-column text (see lisp/mywr.el). Nothing loads until M-x mywr.
(autoload 'mywr "mywr" nil t)

;; Markdown: lisp/markdown-mode.el is an unmodified copy of v2.8 from
;; https://github.com/jrblevin/markdown-mode. Loads on the first Markdown file.
(autoload 'markdown-mode "markdown-mode" nil t)
(add-to-list 'auto-mode-alist '("\\.\\(?:md\\|markdown\\)\\'" . markdown-mode))

;;; Keybindings

;; repeat-mode: after a command, its last key alone runs it again. In a terminal
;; Meta is typed as ESC then the key, which can't be held down, so this lets
;; ESC f f f move three words (and b go back) without retyping ESC. It also
;; turns on Emacs's built-in repeats, e.g. C-x o o o to cycle windows.
(defvar-keymap my/word-motion-repeat-map
  :doc "Keep moving by words with f and b after M-f or M-b."
  :repeat t
  "f" #'forward-word
  "b" #'backward-word)

(repeat-mode 1)

;; hippie-expand on C-f (autoloaded, so nothing loads at startup).
;; Words first; no whole-line/list expansion.
(setq hippie-expand-try-functions-list
      '(try-expand-dabbrev
        try-expand-dabbrev-all-buffers
        try-expand-dabbrev-from-kill
        try-complete-file-name-partially
        try-complete-file-name
        try-complete-lisp-symbol-partially
        try-complete-lisp-symbol)
      hippie-expand-verbose nil)
(keymap-global-set "C-f" #'hippie-expand)

;; dabbrev: match case-insensitively, but insert the expansion as written.
(setq dabbrev-case-fold-search t
      dabbrev-case-replace nil)

;; New splits get the focus.
(defun my/split-window-below ()
  "Split the window horizontally and select the new window."
  (interactive)
  (select-window (split-window-below)))

(defun my/split-window-right ()
  "Split the window vertically and select the new window."
  (interactive)
  (select-window (split-window-right)))

;; C-c t types a backslash (translated, so it works in the minibuffer too).
(keymap-set key-translation-map "C-c t" "\\")

(keymap-global-set "C-x 2" #'my/split-window-below)
(keymap-global-set "C-x 3" #'my/split-window-right)

;;; Recent files

;; Remember the last 12 files. recentf is enabled once Emacs is idle (or on
;; first use of C-x r) so loading it and reading its list stays out of startup.
(setq recentf-max-saved-items 12)
(defun my/recentf-enable ()
  "Enable `recentf-mode' once, keeping its cleanup message out of the echo area."
  (unless (bound-and-true-p recentf-mode)
    (let ((inhibit-message t))
      (recentf-mode 1))))

(run-with-idle-timer 1 nil #'my/recentf-enable)

(defun my/recentf-open ()
  "Pick a recent file in the minibuffer (fido), enabling `recentf-mode' if needed."
  (interactive)
  (my/recentf-enable)
  (call-interactively #'recentf-open))

(keymap-global-set "C-x r" #'my/recentf-open)

;; Report startup time.
(add-hook 'emacs-startup-hook
          (lambda ()
            (message "Emacs started in %s with %d garbage collections."
                     (emacs-init-time "%.3f seconds") gcs-done)))
