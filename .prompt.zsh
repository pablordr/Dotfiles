# Prompt:  path (git branch) %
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

  PROMPT="%F{#CC6B49}%~%f${git_part} %# "
}

add-zsh-hook precmd _prompt_build
