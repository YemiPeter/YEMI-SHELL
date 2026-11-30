#!/bin/sh
pgrep -f "lock_shell.qml" >/dev/null 2>&1 && exit 0
[ -n "$WAYLAND_DISPLAY" ] && export XDG_SESSION_TYPE="wayland"
exec ~/.local/share/quickshell-lockscreen/lock.sh "$@"
