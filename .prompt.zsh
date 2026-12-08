# Prompt:  [host] path (git branch) %
# Set HOST_IN_PROMPT=true in ~/.private to show the short hostname.
# path uses ~ for $HOME; the (git branch) part is hidden outside git repos.
#
# Claude/Anthropic-inspired colors, picked as mid-tones so they stay
# readable on both light and dark terminal backgrounds:
#   clay  #CC6B49 - path
#   olive #788C5D - git branch
#   `%` uses the terminal's default foreground, so it always contrasts.

autoload -Uz add-zsh-hook

_prompt_build() {
  local branch
  branch=$(git symbolic-ref --short -q HEAD 2>/dev/null) \
    || branch=$(git rev-parse --short HEAD 2>/dev/null)   # detached HEAD: short hash

  local git_part=''
  # ${branch//\%/%%} escapes any % in the name so it isn't read as a prompt code.
  [[ -n $branch ]] && git_part=" %F{#788C5D}(${branch//\%/%%})%f"

  local host_part=''
  [[ ${HOST_IN_PROMPT:-} == true ]] && host_part='%F{#707070}[%m]%f '

  PROMPT="${host_part}%F{#CC6B49}%~%f${git_part} %# "
}

add-zsh-hook precmd _prompt_build

# Ctrl+T switches the terminal between Claude dark and Claude light by
# setting its colors with OSC escapes: OSC 11 = background, OSC 10 = text.
# The choice is saved, so new shells open in the last mode you picked.
# (Replaces Ctrl+T's default, transpose-chars.)
typeset -gA _claude_theme=(
  dark  '#262624 #FAF9F5'   # background text
  light '#FAF9F5 #141413'
)
_claude_theme_file=${XDG_STATE_HOME:-$HOME/.local/state}/zsh/claude-theme

_claude_theme_apply() {
  local colors=(${=_claude_theme[$1]})
  printf '\e]11;%s\a\e]10;%s\a' $colors[1] $colors[2] > /dev/tty
}

_claude_theme_toggle() {
  local current next
  [[ -r $_claude_theme_file ]] && current=$(<$_claude_theme_file)
  [[ $current == dark ]] && next=light || next=dark
  _claude_theme_apply $next
  mkdir -p ${_claude_theme_file:h} && print -r -- $next > $_claude_theme_file
}
zle -N _claude_theme_toggle
bindkey '^T' _claude_theme_toggle

# Re-apply the saved mode when a shell starts (only once one has been picked).
#[[ -r $_claude_theme_file && -t 1 ]] && _claude_theme_apply "$(<$_claude_theme_file)"
