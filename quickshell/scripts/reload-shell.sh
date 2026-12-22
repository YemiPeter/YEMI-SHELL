#!/usr/bin/env bash
# Dev reload: stop the running shell, then relaunch through the guarded
# start-shell.sh (which waits for Wayland/skwd and avoids duplicates).
set -u

RICE="${RICE_HOME:-$HOME/.config}"
CONFIG="$RICE/quickshell/shell.qml"

qs -p "$CONFIG" kill 2>/dev/null || pkill -xf "(/usr/bin/)?quickshell -p $CONFIG( .*)?" 2>/dev/null || true

# Wait (max ~3s) for the old instance to release the single-instance lock.
for _ in $(seq 1 15); do
    pgrep -xf "(/usr/bin/)?quickshell -p $CONFIG( .*)?" >/dev/null 2>&1 || break
    sleep 0.2
done

exec bash "$RICE/quickshell/scripts/start-shell.sh"
