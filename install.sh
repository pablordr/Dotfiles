#!/usr/bin/env bash
# Symlink dotfiles from this repo into $HOME.
# Safe to re-run: existing links are left alone, other files are backed up
# (into ~/Backup if that folder exists, otherwise next to the file as *.backup.<time>).
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/Backup"

# Colors only when writing to a terminal.
if [ -t 1 ]; then
  bold=$'\e[1m' dim=$'\e[2m' green=$'\e[32m' yellow=$'\e[33m' blue=$'\e[34m' reset=$'\e[0m'
else
  bold='' dim='' green='' yellow='' blue='' reset=''
fi

# Show paths under $HOME as ~/...
tilde() { printf '%s' "${1/#$HOME/~}"; }

status() {  # status <color> <symbol> <label> <message>
  printf '  %s%s %-7s%s %s\n' "$1" "$2" "$3" "$reset" "$4"
}

linked=0 skipped=0 backed_up=0

# link <repo path> [<path under $HOME>]  (dest defaults to the same path)
link() {
  local src="$DOTFILES_DIR/$1"
  local dest="$HOME/${2:-$1}"
  mkdir -p "$(dirname "$dest")"

  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    status "$dim" "✓" "ok" "$(tilde "$dest")"
    skipped=$((skipped + 1))
    return
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    local backup
    if [ -d "$BACKUP_DIR" ]; then
      # Keep the path under $HOME, e.g. ~/Backup/Library/.../settings.json;
      # add a timestamp only if an earlier backup is already there.
      backup="$BACKUP_DIR/${2:-$1}"
      if [ -e "$backup" ] || [ -L "$backup" ]; then
        backup="$backup.$(date +%Y%m%d%H%M%S)"
      fi
      mkdir -p "$(dirname "$backup")"
    else
      backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    fi
    mv "$dest" "$backup"
    status "$yellow" "↺" "backup" "$(tilde "$dest") ${dim}→ $(tilde "$backup")${reset}"
    backed_up=$((backed_up + 1))
  fi

  ln -s "$src" "$dest"
  status "$green" "+" "linked" "$(tilde "$dest") ${dim}→ $1${reset}"
  linked=$((linked + 1))
}

section() { printf '\n%s%s%s\n' "$bold$blue" "$1" "$reset"; }

printf '%sdotfiles%s %sfrom %s%s\n' "$bold" "$reset" "$dim" "$(tilde "$DOTFILES_DIR")" "$reset"

section "Shell & git"
link .zshrc
# Not in the repo: only linked on machines that have their own copy here.
if [ -e "$DOTFILES_DIR/.gitconfig" ]; then link .gitconfig; fi

section "Ghostty"
link config.ghostty "Library/Application Support/com.mitchellh.ghostty/config.ghostty"

section "VS Code"
link vscode/settings.json "Library/Application Support/Code/User/settings.json"
link vscode/keybindings.json "Library/Application Support/Code/User/keybindings.json"

# bin/ isn't symlinked: .zshrc puts it on $PATH, resolved from the ~/.zshrc link.
section "Commands"
commands=$(cd "$DOTFILES_DIR/bin" && ls | tr '\n' ' ')
status "$green" "→" "PATH" "bin/ is added to \$PATH by .zshrc ${dim}(${commands% })${reset}"

printf '\n%sDone:%s %d linked, %d already ok, %d backed up\n' \
  "$bold" "$reset" "$linked" "$skipped" "$backed_up"
printf '%sOpen a new shell (or run: source ~/.zshrc) to pick up the changes.%s\n' "$dim" "$reset"
