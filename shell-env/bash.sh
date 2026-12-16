# YEMI-Shell additions for bash. Sourced from ~/.bashrc by shell-env/setup.sh; edit this file, not ~/.bashrc.
# Only the rice's own bits live here: nothing personal, no keys, no PATH of your own tools.

case $- in *i*) ;; *) return 0 2>/dev/null || exit 0 ;; esac

_yemi_env_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
export RICE_HOME="${RICE_HOME:-$HOME/.config}"

# `fetch`: fastfetch with a random picture (see yemi-fetch for the fallbacks).
fetch() { "$_yemi_env_dir/yemi-fetch" "$@"; }

# Show it once per terminal window, not in nested shells (YEMI_FETCH_DONE is exported).
if [ -z "${YEMI_FETCH_DONE:-}" ] && { [ -n "${DISPLAY:-}" ] || [ -n "${WAYLAND_DISPLAY:-}" ]; }; then
    export YEMI_FETCH_DONE=1
    fetch
fi
