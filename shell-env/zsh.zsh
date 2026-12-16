# YEMI-Shell additions for zsh. Sourced from ~/.zshrc by shell-env/setup.sh; edit this file, not ~/.zshrc.
# Only the rice's own bits live here: nothing personal, no keys, no PATH of your own tools.

[[ -o interactive ]] || return 0

_yemi_env_dir="${${(%):-%x}:A:h}"
export RICE_HOME="${RICE_HOME:-$HOME/.config}"

# `fetch`: fastfetch with a random picture (see yemi-fetch for the fallbacks).
fetch() { "$_yemi_env_dir/yemi-fetch" "$@"; }

# Prompt: powerlevel10k and its settings, unless a framework (e.g. CachyOS's zsh config) already loaded them.
if (( ! ${+functions[prompt_powerlevel9k_setup]} )) && (( ! ${+P9K_VERSION} )); then
    for _f in /usr/share/zsh-theme-powerlevel10k/powerlevel10k.zsh-theme \
              "$HOME/.local/share/powerlevel10k/powerlevel10k.zsh-theme"; do
        [[ -r $_f ]] && { source "$_f"; break; }
    done
    unset _f
    [[ -r ~/.p10k.zsh ]] && source ~/.p10k.zsh
fi

# Plugins from the distro packages (zsh-autosuggestions, zsh-syntax-highlighting), if not already loaded.
(( ${+functions[_zsh_autosuggest_start]} )) || \
    for _f in /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh; do [[ -r $_f ]] && source "$_f"; done
(( ${+functions[_zsh_highlight]} )) || \
    for _f in /usr/share/zsh/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh; do [[ -r $_f ]] && source "$_f"; done
unset _f

# The picture greeting, once, before the first prompt of a terminal window (not in nested shells).
if [[ -z ${YEMI_FETCH_DONE:-} ]] && [[ -n ${DISPLAY:-}${WAYLAND_DISPLAY:-} ]]; then
    export YEMI_FETCH_DONE=1
    autoload -Uz add-zsh-hook
    _yemi_fetch_once() { fetch; add-zsh-hook -d precmd _yemi_fetch_once; }
    add-zsh-hook precmd _yemi_fetch_once
fi
