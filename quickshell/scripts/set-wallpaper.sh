#!/usr/bin/env bash
# set-wallpaper.sh — SINGLE wallpaper setter for YemiShell.
#
# Usage: set-wallpaper.sh <compositor> <action> [path]
#   compositor : "hyprland" | "niri"  (passed in from QML, never re-detected here)
#   action     : "init"  -> restore last wallpaper (or pick one)
#                "set"   -> set the wallpaper given by [path]
#                "restore" -> paint [path] (or last from state) WITHOUT touching the
#                            state file or re-running after-wall.sh color pipeline.
#                            Used for startup restore: re-applies the LIVE
#                            state-file pick via skwd without clobbering the
#                            real state file.
#                (any)   -> pick a random wallpaper from the bag
#
# What init/set/(random) always do:
#   * writes the state file ~/.local/state/quickshell-wallpaper
#   * runs the single color writer after-wall.sh (bash)
# What "restore" does (subset):
#   * re-applies the pick via skwd-helm (no transition on restore)
#   * NO state-file write, NO after-wall.sh, NO hyprctl reload
#     (the state file already names the current on-screen pick; restore is
#      purely "sync skwd onto the same pick the QML backdrop is showing")
# On every compositor:
#   * skwd-helm (skwd-wall v2) is the ONLY paint engine. There is no awww
#     fallback anymore — awww was retired (it double-painted a stale layer
#     behind skwd and desynced from the state file). If the helm apply fails
#     the failure is surfaced (notify-send + exit 1) instead of silently
#     leaving the previous wallpaper up.
#   * Transitions are skwd's own (configured per-wallpaper in its picker's
#     sceneProperties / v2 settings). The old flags.json transition* keys fed
#     the awww path only and are now dead.

set -euo pipefail

COMPOSITOR="${1:-}"
shift || true
CMD="${1:-set}"
shift || true

WPDIR="$HOME/Pictures/Wallpapers"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper"
BAG="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper-bag"
FLAGS_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/flags.json"
SCRIPTS_DIR="$HOME/.config/quickshell/scripts"

# ---------------------------------------------------------------------------
# Wallpaper bag (random/shuffle source). Ported from the old wallpaper.sh so
# the dispatcher is self-contained and the only thing that paints.
# ---------------------------------------------------------------------------
list_pics() {
    find "$WPDIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \)
}

refill_bag() {
    local current="" shuffled
    [ -r "$STATE" ] && current=$(cat "$STATE")
    shuffled=$(list_pics | shuf)
    [ -n "$shuffled" ] || return 0
    if [ "$(printf '%s\n' "$shuffled" | head -n1)" = "$current" ] && [ "$(printf '%s\n' "$shuffled" | wc -l)" -gt 1 ]; then
        shuffled=$(printf '%s\n' "$shuffled" | tail -n +2; printf '%s\n' "$current")
    fi
    mkdir -p "$(dirname "$BAG")"
    printf '%s\n' "$shuffled" > "$BAG"
}

pop_bag() {
    local line refilled=false
    mkdir -p "$(dirname "$BAG")"
    (
        flock 9
        while :; do
            if [ ! -s "$BAG" ]; then
                [ "$refilled" = true ] && exit 1
                refill_bag
                refilled=true
                [ -s "$BAG" ] || exit 1
            fi
            line=$(head -n1 "$BAG")
            tail -n +2 "$BAG" > "$BAG.tmp" && mv "$BAG.tmp" "$BAG"
            if [ -f "$line" ]; then
                printf '%s\n' "$line"
                exit 0
            fi
        done
    ) 9>"$BAG.lock"
}

wait_helm() {
    # skwd-walld starts via systemd with --wait-for-session; helm IPC (wall.sock)
    # may not exist yet when init runs at login. THE WAIT MUST OUTLAST THAT.
    #
    # Measured on this machine: skwd-walld's session detector took 56s to see
    # the Wayland session at boot ("Wayland session ready after 56080 ms" in
    # the journal), because the daemon is started before Hyprland has exported
    # WAYLAND_DISPLAY into the systemd user session. The old 40x0.25s = 10s
    # budget expired ~46s too early, init failed loudly and NOTHING painted the
    # wallpaper — it only appeared once the user re-picked one, by which time
    # skwd was long since up. That was the "wallpaper doesn't start on startup"
    # bug.
    #
    # Wait for the helm IPC socket, not the skwd-walld *process*: the process
    # exists within a second (start-shell.sh's pgrep check passes immediately)
    # while the socket skwd-helm talks to only appears after session detection.
    #
    # Budget: ~90s, polled at 0.5s, which clears the observed 56s worst case
    # with margin while staying well inside the user's patience at login. Long
    # enough to be correct, and a cold-but-healthy boot still starts painting
    # the moment the socket lands rather than waiting out the full budget.
    local i sock="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/skwd-wall-v2/wall.sock"
    for i in $(seq 1 180); do
        if [ -S "$sock" ] && skwd-helm current >/dev/null 2>&1; then
            return 0
        fi
        sleep 0.5
    done
    return 1
}

# Renderer-liveness probe. skwd-walld never holds a Wayland connection itself
# (rendering is delegated to a child: skwd-wall-still for static picks,
# skwd-wall-vk for animated), so "the daemon answers helm" says nothing about
# whether anything is on screen. A renderer counts as alive only if a process
# with its name exists AND is not a zombie: start-shell.sh documented a
# session where the dead renderer lingered unreaped, which a bare pgrep would
# misread as healthy. skwd-wall-scan (the library scanner) is deliberately
# not probed — it is not a renderer.
renderer_alive() {
    local pid
    for pid in $(pgrep -x skwd-wall-still || true; pgrep -x skwd-wall-vk || true); do
        case "$(ps -o stat= -p "$pid" 2>/dev/null)" in
            Z*) continue ;;
            ?*) return 0 ;;
        esac
    done
    return 1
}

fail_loud() {
    echo "[set-wallpaper] ERROR: $1" >&2
    command -v notify-send >/dev/null 2>&1 && \
        notify-send -u critical -a set-wallpaper "Wallpaper error" "$1" >/dev/null 2>&1 || true
}

# ---------------------------------------------------------------------------
# Animated picks (GIF/video). skwd paints these NATIVELY (skwd-wall-vk /
# skwd-paper-v2, "video" type — verified live, shader crossfade included).
# The old mpvpaper pipeline (list_outputs/stop_mpvpaper/start_mpvpaper/
# first_frame) was deleted after native playback was confirmed: no external
# video engine, no first-frame cache, one renderer for everything.
# ---------------------------------------------------------------------------
is_animated() {
    case "${1,,}" in
        *.mp4|*.webm|*.mkv|*.avi|*.mov|*.gif) return 0 ;;
        *) return 1 ;;
    esac
}

# ---------------------------------------------------------------------------
# Resolve the target picture
# ---------------------------------------------------------------------------
case "$CMD" in
    init)
        if [ -r "$STATE" ] && pic=$(cat "$STATE") && [ -f "$pic" ]; then
            :
        else
            pic=$(pop_bag) || true
        fi
        ;;
    set)
        pic="${1:-}"
        [ -f "$pic" ] || { echo "[set-wallpaper] no such wallpaper: $pic" >&2; exit 1; }
        ;;
    restore)
        # "restore" = re-apply via skwd without touching state file or color
        # pipeline. Path arg is the live state-file pick from Walls.restoreProc;
        # if absent (state file empty on first run) fall back to STATE (same
        # as init).
        if [ $# -ge 1 ] && [ -n "${1:-}" ] && [ -f "${1:-}" ]; then
            pic="$1"
        elif [ -r "$STATE" ] && pic=$(cat "$STATE") && [ -f "$pic" ]; then
            :
        else
            pic=$(pop_bag) || true
        fi
        ;;
    *)
        pic=$(pop_bag) || true
        ;;
esac

[ -n "$pic" ] || exit 0

# ---------------------------------------------------------------------------
# skwd readiness (boot race): skwd-walld runs via systemd --wait-for-session,
# so at login the helm IPC socket may lag the shell's first init paint. Wait
# briefly; init failing to reach skwd is a loud, visible error, not a silent
# stale desktop.
# ---------------------------------------------------------------------------
if ! wait_helm; then
    fail_loud "skwd-walld unreachable (skwd-helm current timed out); wallpaper not painted"
    exit 1
fi

# ---------------------------------------------------------------------------
# Renderer-liveness guard. skwd-helm applying the SAME pick the daemon already
# has booked is a no-op — correct while the renderer child is alive, but the
# daemon never verifies its child, and two real boot cases leave the
# bookkeeping lying with a blank screen:
#   * fresh boot: the daemon's session detector can fire before the
#     compositor's Wayland socket listens (journal 2026-10-27: detector
#     07:45:01.2 vs niri socket 07:45:01.7); the renderer it spawns dies, and
#     every same-pick apply then no-ops (07:45:05: "no-op, already applied"
#     while the screen was still blank).
#   * re-login: the renderer died with the previous compositor (Io error:
#     Broken pipe) and the surviving daemon never respawns it; nothing paints
#     until the user's first explicit pick.
# No helm verb forces a repaint of the current pick (pause/resume only freeze
# animated playback), so the recovery is bouncing the daemon: a restart re-runs
# session detection against the now-listening socket and respawns the
# renderer. The apply below then converges on the right pick — a real paint if
# the daemon's own restore landed on a different one, a healthy no-op if it
# landed on the same one.
# ---------------------------------------------------------------------------
if ! renderer_alive; then
    if ! systemctl --user restart skwd-walld.service; then
        fail_loud "skwd renderer is dead and the skwd-walld.service restart failed"
        exit 1
    fi
    wait_helm || { fail_loud "skwd-walld did not come back after restart"; exit 1; }
fi

# ---------------------------------------------------------------------------
# Animated-wallpaper engine flags (mpvpaper). See is_animated() above.
# NOTE: the old transitionEnable/transitionType/... flags.json keys were only
# ever consumed by the retired awww paint path. skwd owns transitions now
# (per-wallpaper via its own settings), so those keys are dead and are not
# read here anymore.
# ---------------------------------------------------------------------------
V_ENGINE="$(jq -r '.wallpaperVideoEngine // true' "$FLAGS_FILE" 2>/dev/null || echo true)"

# ---------------------------------------------------------------------------
# Record the choice (QML Backdrop reads this on every compositor)
# SKIPPED for "restore": the state file already names the real on-screen pick.
# Restore re-applies via skwd from the live state-file pick, which must NOT
# be rewritten (it already names the on-screen pick; restore's job is purely
# to sync skwd to it, never to touch the state file).
# ---------------------------------------------------------------------------
if [ "$CMD" != "restore" ]; then
    mkdir -p "$(dirname "$STATE")"
    printf '%s\n' "$pic" > "$STATE"
fi

# ---------------------------------------------------------------------------
# Paint — every compositor. Engine selection: skwd-helm (v2) is the ONLY
# engine. awww was retired (it painted a stale layer behind skwd's and
# desynced from the state file); the flags.json transition* keys fed only
# that dead awww path. Transitions are skwd's own, configured per-wallpaper
# in its picker (sceneProperties) / v2 settings.
#
# Animated picks (GIF/video) are painted NATIVELY by skwd (skwd-wall-vk /
# skwd-paper-v2 render them as "video" type — verified live: `skwd-helm apply
# dancing-cat.gif` launched skwd-wall-vk with a --transition-from shader
# crossfade). No mpvpaper, no first-frame extraction: PAINT_PIC is always the
# pick itself, so the color pipeline sees the real media file (after-wall.sh
# extracts its own frame / falls back internally if image-only). "restore"
# is a pure re-apply of the pick already on screen.
#
# The wallpaperVideoEngine flag is kept as a master kill-switch for animated
# picks: if the user turns it OFF, animated files are refused with a loud
# error instead of being painted (skwd would play them anyway otherwise).
# ---------------------------------------------------------------------------
PAINT_PIC="$pic"
if [ "$CMD" != "restore" ] && [ "$V_ENGINE" != "true" ] && is_animated "$pic"; then
    fail_loud "animated wallpaper picked but wallpaperVideoEngine is off: $pic"
    exit 1
fi
if ! skwd-helm apply "$pic"; then
    fail_loud "skwd-helm apply failed: $pic"
    exit 1
fi
# Post-apply verification: if the daemon accepted the apply but no renderer
# came up within a few seconds (the restart above did not help, GPU-side
# failure), say so loudly instead of leaving a silently blank desktop. The
# pick IS recorded at this point, so this is a warning, not a failure exit.
_renderer_ok() {
    local i
    for i in $(seq 1 6); do
        renderer_alive && return 0
        sleep 0.5
    done
    return 1
}
_renderer_ok || fail_loud "skwd accepted the apply but no renderer process came up; the screen may be blank"
if [ "$COMPOSITOR" = "hyprland" ] && [ "$CMD" != "restore" ]; then
    hyprctl reload >/dev/null 2>&1 || true
fi

# ---------------------------------------------------------------------------
# Single color writer (init/set/random only). Restore never runs the color
# pipeline on purpose: the on-screen wallpaper hasn't changed (we're just
# re-syncing skwd to the pick already on screen), so the palette stays
# correct and we avoid re-triggering wallust / reload storms.
# ---------------------------------------------------------------------------
# Static palette mode pins the palette; never re-derive colors from the wallpaper.
PALETTE_MODE="$(jq -r '.paletteMode // "dynamic"' "$FLAGS_FILE" 2>/dev/null || echo dynamic)"
if [ "$CMD" != "restore" ] && [ "$PALETTE_MODE" = "dynamic" ]; then
    bash "$SCRIPTS_DIR/after-wall.sh" "dynamic" "$PAINT_PIC" >/dev/null 2>&1 || true
fi
