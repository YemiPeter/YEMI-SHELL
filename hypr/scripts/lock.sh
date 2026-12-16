#!/bin/sh
# Lock the screen with the qylock lock screen. hypridle's lock_cmd runs this.
# Already locked? Do nothing. Match the lock screen's own quickshell process, not any process whose
# command line happens to mention lock_shell.qml (an editor or `git diff` would otherwise stop the lock).
pgrep -f 'quickshell -p .*lock_shell\.qml' >/dev/null 2>&1 && exit 0
[ -n "$WAYLAND_DISPLAY" ] && export XDG_SESSION_TYPE="wayland"

LOCK_SH="$HOME/.local/share/quickshell-lockscreen/lock.sh"
if [ ! -x "$LOCK_SH" ]; then
    # A lock that silently does nothing is worse than an error: say so.
    echo "hypr/scripts/lock.sh: $LOCK_SH is missing or not executable; the screen will not lock" >&2
    if command -v notify-send >/dev/null 2>&1; then
        notify-send -u critical "YEMI-Shell lock screen" "$LOCK_SH is missing or not executable, so the screen will not lock. Run qylock/setup.sh" 2>/dev/null || true
    fi
    exit 1
fi

exec "$LOCK_SH" "$@"
