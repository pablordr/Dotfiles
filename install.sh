#!/usr/bin/env bash
# Symlink dotfiles from this repo into $HOME.
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# link <repo path> [<path under $HOME>]  (dest defaults to the same path)
link() {
  local src="$DOTFILES_DIR/$1"
  local dest="$HOME/${2:-$1}"
  mkdir -p "$(dirname "$dest")"

  if [ -L "$dest" ] && [ "$(readlink "$dest")" = "$src" ]; then
    echo "ok       $dest -> $src"
    return
  fi

  if [ -e "$dest" ] || [ -L "$dest" ]; then
    local backup="$dest.backup.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    echo "backup   $dest -> $backup"
  fi

  ln -s "$src" "$dest"
  echo "linked   $dest -> $src"
}

link .zshrc
link .gitconfig
link config.ghostty "Library/Application Support/com.mitchellh.ghostty/config.ghostty"
link vscode/settings.json "Library/Application Support/Code/User/settings.json"
link vscode/keybindings.json "Library/Application Support/Code/User/keybindings.json"
