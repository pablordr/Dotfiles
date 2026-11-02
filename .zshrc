# Dotfiles repo location, resolved from this file (follows the ~/.zshrc symlink)
_dotfiles=${${(%):-%x}:A:h}

export PATH="$HOME/.local/bin:$PATH"

# Aliases
source $_dotfiles/.aliases

unset _dotfiles
