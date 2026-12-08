;;; mywr.el --- Centered 80-column text -*- lexical-binding: t -*-

;; `mywr' switches the current buffer to `text-mode' and centers an
;; 80-character column. Lines auto-fill at that width. The text stays
;; left-aligned inside the column.

;;; Code:

(defvar mywr-width 80
  "Width of the text column, in characters.")

(defvar mywr--buffers nil
  "Buffers in which `mywr-mode' is enabled.")

(defvar mywr--adjusting nil
  "Non-nil while margins are being updated, so the change hook does not re-enter.")

(defun mywr--center (window)
  "Give WINDOW margins that leave an `mywr-width' column in the middle."
  (let* ((margins (window-margins window))
         (available (+ (window-body-width window)
                       (or (car margins) 0)
                       (or (cdr margins) 0)))
         (extra (max 0 (- available mywr-width)))
         (left (/ extra 2))
         (right (- extra left)))
    (unless (and (= left (or (car margins) 0))
                 (= right (or (cdr margins) 0)))
      (set-window-margins window
                          (and (> left 0) left)
                          (and (> right 0) right))
      (set-window-parameter window 'mywr t))))

(defun mywr--clear (window)
  "Remove the margins `mywr-mode' put on WINDOW."
  (when (window-parameter window 'mywr)
    (set-window-parameter window 'mywr nil)
    ;; Back to the buffer's own margins (e.g. a default `left-margin-width').
    (let ((buffer (window-buffer window)))
      (set-window-margins window
                          (buffer-local-value 'left-margin-width buffer)
                          (buffer-local-value 'right-margin-width buffer)))))

(defun mywr--adjust (&rest _)
  "Center every `mywr-mode' window and clear margins on the others."
  (unless mywr--adjusting
    (let ((mywr--adjusting t))
      (dolist (frame (frame-list))
        (dolist (window (window-list frame 'no-mini))
          (if (buffer-local-value 'mywr-mode (window-buffer window))
              (mywr--center window)
            (mywr--clear window)))))))

(defun mywr--around-split (orig &optional window size side pixelwise)
  "Call ORIG to split WINDOW after clearing margins, then center again.
A wide margin counts toward the window's minimum size, so a window that
looks large enough can still refuse to split until the margins are gone."
  (let ((window (or window (selected-window))))
    (if (not (and (window-live-p window)
                  (buffer-local-value 'mywr-mode (window-buffer window))
                  (window-parameter window 'mywr)))
        (funcall orig window size side pixelwise)
      (condition-case err
          (prog1
              (let ((mywr--adjusting t))
                (mywr--clear window)
                (funcall orig window size side pixelwise))
            (mywr--adjust))
        (error
         (mywr--adjust)
         (signal (car err) (cdr err)))))))

(defun mywr--listen (on)
  "Install the window hooks when ON is non-nil, otherwise remove them."
  (if on
      (progn
        (add-hook 'window-configuration-change-hook #'mywr--adjust)
        (add-hook 'window-size-change-functions #'mywr--adjust)
        (advice-add 'split-window :around #'mywr--around-split))
    (remove-hook 'window-configuration-change-hook #'mywr--adjust)
    (remove-hook 'window-size-change-functions #'mywr--adjust)
    (advice-remove 'split-window #'mywr--around-split)))

(defun mywr--drop ()
  "Forget this buffer and clear the margins in its windows."
  (setq mywr--buffers (delq (current-buffer) mywr--buffers))
  (dolist (window (get-buffer-window-list nil nil t))
    (mywr--clear window))
  (unless mywr--buffers
    (mywr--listen nil)))

(define-minor-mode mywr-mode
  "Center a left-aligned column of `mywr-width' characters.
`auto-fill-mode' breaks lines at that width while the mode is on."
  :lighter " wr"
  (if mywr-mode
      (progn
        ;; Wrap at the window edge, which the margins place at `mywr-width'.
        (setq-local truncate-lines nil)
        (setq-local fill-column mywr-width)
        (auto-fill-mode 1)
        (add-hook 'kill-buffer-hook #'mywr--drop nil t)
        (unless (memq (current-buffer) mywr--buffers)
          (push (current-buffer) mywr--buffers))
        (when (null (cdr mywr--buffers))
          (mywr--listen t))
        (mywr--adjust))
    (auto-fill-mode -1)
    (kill-local-variable 'fill-column)
    (kill-local-variable 'truncate-lines)
    (remove-hook 'kill-buffer-hook #'mywr--drop t)
    (mywr--drop)))

(defun mywr ()
  "Toggle a centered 80-column view in `text-mode'.
`text-mode' is turned on first: entering it clears local variables, which
would otherwise switch `mywr-mode' straight back off."
  (interactive)
  (if mywr-mode
      (mywr-mode -1)
    (unless (eq major-mode 'text-mode)
      (text-mode))
    (mywr-mode 1)))

(provide 'mywr)

;;; mywr.el ends here
