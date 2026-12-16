# Greeting: fastfetch with a random picture, once per terminal window. The logic lives in
# shell-env/yemi-fetch so bash, zsh and fish all behave the same.
if status is-interactive; and test -n "$WAYLAND_DISPLAY$DISPLAY"; and test -z "$YEMI_FETCH_DONE"
    set -l rice (set -q RICE_HOME; and echo $RICE_HOME; or echo $HOME/.config)
    if test -x "$rice/shell-env/yemi-fetch"
        set -gx YEMI_FETCH_DONE 1
        "$rice/shell-env/yemi-fetch"
    else
        fastfetch
    end
end

# `fetch` in a prompt runs it again.
function fetch --description 'fastfetch with a random picture'
    set -l rice (set -q RICE_HOME; and echo $RICE_HOME; or echo $HOME/.config)
    "$rice/shell-env/yemi-fetch" $argv
end
