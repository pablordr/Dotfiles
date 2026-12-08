;;; early-init.el -*- lexical-binding: t -*-

;; Terminal-only configuration: run Emacs as `emacs -nw' (or `emacsclient -t').
;; Nothing here sets up graphical frames (fonts, tool/scroll bars, sizing).

;; Don't garbage-collect during startup; restore a sane threshold afterwards.
(setq gc-cons-threshold most-positive-fixnum)
(add-hook 'emacs-startup-hook
          (lambda () (setq gc-cons-threshold (* 16 1024 1024))))

;; libgccjit derives -mmacosx-version-min=18.0 from the Darwin 27 kernel, which
;; clang rejects; pin a valid deployment target so native compilation works.
(setq native-comp-driver-options '("-mmacosx-version-min=15.0"))

;; No external packages: don't load package.el or activate anything from elpa/.
(setq package-enable-at-startup nil)

;; No menu bar, including on emacsclient -t frames.
(push '(menu-bar-lines . 0) default-frame-alist)
(setq menu-bar-mode nil)
