#!/usr/bin/env bash
# Symlink this terminal Emacs configuration into ~/.emacs.d. Safe to re-run.
#
# Only the init files are linked: init.el locates lisp/ and themes/ through its
# own symlink, and ~/.emacs.d stays a real directory so that generated state
# (eln-cache/, custom.el, backups) never ends up in this repository.
#
# A symlink already in the way is repointed; a real file is moved aside to
# <file>.bak.<time> first.
set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
target="$HOME/.emacs.d"

mkdir -p "$target"

for file in early-init.el init.el; do
  src="$repo/$file"
  dest="$target/$file"

  if [ -L "$dest" ]; then
    old="$(readlink "$dest")"
    if [ "$old" = "$src" ]; then
      echo "ok      $dest"
      continue
    fi
    rm "$dest"
    echo "relink  $dest (was -> $old)"
  elif [ -e "$dest" ]; then
    backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dest" "$backup"
    echo "backup  $dest -> $backup"
  fi

  ln -s "$src" "$dest"
  echo "link    $dest -> $src"
done

# Emacs prefers these over ~/.emacs.d/init.el, which would ignore the link.
for shadow in "$HOME/.emacs" "$HOME/.emacs.el" "$HOME/.config/emacs"; do
  if [ -e "$shadow" ]; then
    echo "warning: $shadow may take precedence over $target; remove it" >&2
  fi
done
