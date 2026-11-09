# Dotfiles repo location, resolved from this file (follows the ~/.zshrc symlink)
_dotfiles=${${(%):-%x}:A:h}

export PATH="$HOME/.local/bin:$PATH"

# Aliases and prompt
source $_dotfiles/.aliases
source $_dotfiles/.prompt.zsh

unset _dotfiles
