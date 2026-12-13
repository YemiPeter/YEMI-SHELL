#!/usr/bin/env bash
# skwd-wall-sync.sh — return-path glue between skwd-wall v2 and YemiShell.
#
# Streams `skwd-helm watch` (JSON events) and, on every skwd.wall.applied
# event, writes the applied path into the shell's state file. This keeps
# Backdrop, the pill and the color pipeline in sync when a wallpaper is
# picked from skwd's OWN picker ($mod+Shift+W -> skwd-wall-v2), which does
# not go through set-wallpaper.sh.
#
# Idempotent with the dispatcher: picks made through set-wallpaper.sh emit
# the same daemon event, but the hook then writes the very path the
# dispatcher already wrote — a no-op rewrite, never a fight.
#
# Runs as a long-lived Quickshell Process (started by Walls.qml) and must die
# with the shell. A plain `skwd-helm watch | while` pipeline did not: killing
# or crashing the shell left the pipeline orphaned to init, and every restart
# added another copy that re-ran the colour pipeline on each pick. Now:
#   * setpriv --pdeathsig sends this script TERM when its parent dies, even
#     on a crash or SIGKILL (re-exec below keeps the same PID and parent);
#   * the loop runs in this process (no pipeline subshell), reading the
#     watcher through a fd, so TERM interrupts `read` and the EXIT trap
#     kills the skwd-helm child.
#
# On every applied event it (1) writes the state file and (2) drives the
# single color writer after-wall.sh, because picking from skwd's own picker
# never touches set-wallpaper.sh. Without step (2) a skwd-picker pick left
# the wallpaper right and the palette stale.
set -uo pipefail

if [ -z "${_SKWD_SYNC_PDEATH:-}" ] && command -v setpriv >/dev/null 2>&1; then
    export _SKWD_SYNC_PDEATH=1
    exec setpriv --pdeathsig TERM -- "$BASH" "$0" "$@"
fi
unset _SKWD_SYNC_PDEATH

STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper"
FLAGS="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/flags.json"
AFTER_WALL="$(cd "$(dirname "$0")" && pwd)/after-wall.sh"
mkdir -p "$(dirname "$STATE")"

exec {watch_fd}< <(skwd-helm watch 2>/dev/null)
watch_pid=$!
trap 'kill "$watch_pid" 2>/dev/null' EXIT
trap 'exit 0' TERM INT HUP

while IFS= read -r line <&"$watch_fd"; do
    # Cheap pre-filter before paying for jq on every event line.
    case "$line" in
        *'"skwd.wall.applied"'*) ;;
        *) continue ;;
    esac
    path="$(printf '%s' "$line" | jq -r '.data.path // empty' 2>/dev/null)" || continue
    [ -n "$path" ] && [ -f "$path" ] || continue
    # Only rewrite when it actually differs (avoids needless Backdrop reloads).
    changed=0
    [ "$(cat "$STATE" 2>/dev/null)" = "$path" ] || changed=1
    [ "$changed" = "1" ] && printf '%s\n' "$path" > "$STATE"

    # On Niri, animated wallpapers are rendered by the shell's own Backdrop, so
    # drop any skwd renderer that this pick may have spawned, letting the
    # effected backdrop layer show through.
    case "${XDG_CURRENT_DESKTOP:-}" in
        *[Nn]iri*) case "$path" in
            *.mp4|*.webm|*.mkv|*.avi|*.mov|*.gif)
                pkill -f 'skwd-wall-vk|skwd-wall-paper|skwd-paper-v2' 2>/dev/null || true ;;
        esac ;;
    esac

    # Re-theme on real changes only: skwd emits the same applied event for the
    # picks set-wallpaper.sh already coloured, and re-running the pipeline on
    # those would duplicate work and cause a visible palette flicker.
    [ "$changed" = "1" ] || continue
    # Force the shell's Backdrop to re-read the state file (inotify can miss
    # rapid/atomic rewrites, leaving it stuck on the previous wallpaper).
    qs ipc call wallpaper reload 2>/dev/null || true
    # Static palette mode pins the palette, so only dynamic mode re-themes.
    # Read per event: this process lives as long as the shell, and the user
    # can switch modes in Settings meanwhile.
    palette_mode="$(jq -r '.paletteMode // "dynamic"' "$FLAGS" 2>/dev/null || echo dynamic)"
    [ "$palette_mode" = "dynamic" ] || continue
    "$AFTER_WALL" "${YEMI_MOOD:-$(jq -r '.systemMood // "dark"' "$FLAGS" 2>/dev/null || echo dark)}" "$path" || true
done
