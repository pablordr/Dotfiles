# Dotfiles repo location, resolved from this file (follows the ~/.zshrc symlink)
_dotfiles=${${(%):-%x}:A:h}

export PATH="$HOME/.local/bin:$PATH"

# zsh-z: `z <part of path>` jumps to frequently used folders.
source $_dotfiles/zsh/zsh-z/zsh-z.plugin.zsh

# Aliases and prompt
source $_dotfiles/.aliases
source $_dotfiles/.prompt.zsh

unset _dotfiles
