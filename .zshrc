# Startup timer (message printed at the end of this file)
zmodload zsh/datetime
typeset -F _zshrc_start=$EPOCHREALTIME

# Dotfiles repo location, resolved from this file (follows the ~/.zshrc symlink)
_dotfiles=${${(%):-%x}:A:h}

export PATH="$_dotfiles/bin:$HOME/.local/bin:$PATH"

# Machine-specific settings (not in git). Sourced before compinit
# because it adds completion directories to $fpath.
if [[ -r $HOME/.private ]]; then
  source "$HOME/.private"
fi

# zsh-z: `z <part of path>` jumps to frequently used folders.
# Loaded before compinit because it adds its completion to $fpath.
source $_dotfiles/zsh/zsh-z/zsh-z.plugin.zsh

# Completions: use the cached dump (-C skips the slow security check);
# do a full rebuild if the dump is missing, older than 24h, or older
# than this file (so newly added completions show up right away).
autoload -Uz compinit
_zcompdump=${ZDOTDIR:-$HOME}/.zcompdump
_stale=( $_zcompdump(N.mh+24) )
if [[ ! -s $_zcompdump || -n $_stale || ${${(%):-%x}:A} -nt $_zcompdump ]]; then
  compinit
  touch $_zcompdump  # compinit doesn't rewrite an unchanged dump
else
  compinit -C
fi
unset _zcompdump _stale

# Completion menu: list with descriptions, grouped, selectable
zmodload zsh/complist
zstyle ':completion:*' menu select                          # Tab opens a menu you move through with Tab/arrows
zstyle ':completion:*' verbose yes                          # show descriptions for options/commands
zstyle ':completion:*' group-name ''                        # group matches by type
zstyle ':completion:*' list-colors ''                       # color files like ls
zstyle ':completion:*' list-prompt '%S%p: Tab for more%s'   # scroll long lists
bindkey -M menuselect '^[[Z' reverse-menu-complete          # Shift-Tab goes back


# History
HISTFILE="$HOME/.zsh_history"
HISTSIZE=50000                 # lines kept in memory this session
SAVEHIST=50000                 # lines persisted to HISTFILE
setopt SHARE_HISTORY           # read/write history across sessions live
setopt EXTENDED_HISTORY        # record timestamps
setopt HIST_IGNORE_ALL_DUPS    # drop older duplicate commands
setopt HIST_IGNORE_SPACE       # skip commands typed with a leading space
setopt HIST_REDUCE_BLANKS      # trim redundant whitespace

# Aliases and prompt
source $_dotfiles/.aliases
source $_dotfiles/.prompt.zsh

# zsh-autosuggestions: grey suggestion from history as you type; → accepts it.
# Loaded last because it wraps the line editor widgets defined above.
source $_dotfiles/zsh/zsh-autosuggestions/zsh-autosuggestions.zsh

unset _dotfiles

printf 'zshrc loaded in %.0f ms\n' $(( (EPOCHREALTIME - _zshrc_start) * 1000 ))
unset _zshrc_start
