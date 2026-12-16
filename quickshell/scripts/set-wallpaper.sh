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
#     the failure is surfaced (exit 1 and a status file the Wallpaper screen
#     shows, see report() below) instead of silently leaving the previous
#     wallpaper up.
#   * Transitions are skwd's own (configured per-wallpaper in its picker's
#     sceneProperties / v2 settings). The old flags.json transition* keys fed
#     the awww path only and are now dead.

set -euo pipefail

COMPOSITOR="${1:-}"
shift || true
CMD="${1:-set}"
shift || true

WPDIR="${RICE_WALLPAPERS:-$HOME/Pictures/Wallpapers}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper"
BAG="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper-bag"
FLAGS_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/flags.json"
SCRIPTS_DIR="${RICE_HOME:-$HOME/.config}/quickshell/scripts"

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
    for i in $(seq 1 "${WALL_HELM_WAIT_TRIES:-180}"); do
        if [ -S "$sock" ] && skwd-helm current >/dev/null 2>&1; then
            return 0
        fi
        sleep "${WALL_HELM_WAIT_STEP:-0.5}"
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

# The last outcome, for the Wallpaper screen (and the doctor): one JSON object
# {level: ok|warn|fail, code, message, hint, time}. A success clears an old
# failure. Written atomically; needs jq (silently skipped without it).
STATUS="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/wallpaper-status.json"
report() {   # level code message hint
    command -v jq >/dev/null 2>&1 || return 0
    mkdir -p "$(dirname "$STATUS")" 2>/dev/null || return 0
    jq -n -c --arg level "$1" --arg code "${2:-}" --arg message "${3:-}" --arg hint "${4:-}" \
        --argjson time "$(date +%s)" '{level:$level, code:$code, message:$message, hint:$hint, time:$time}' \
        > "$STATUS.tmp" 2>/dev/null && mv -f "$STATUS.tmp" "$STATUS" || true
}

die() {   # code message hint
    echo "[set-wallpaper] ERROR: $2" >&2
    report fail "$1" "$2" "${3:-}"
    exit 1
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

# Without skwd nothing can paint. Say so at once instead of waiting 90 s for a
# socket that will never appear.
command -v skwd-helm >/dev/null 2>&1 \
    || die skwd-missing "skwd is not installed, so no wallpaper can be painted" \
           "install skwd: paru -S skwd-deck-bin skwd-wall-v2-bin skwd-paper-bin"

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
        [ -f "$pic" ] || die no-such-file "no such wallpaper: $pic" "pick another wallpaper"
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

# Nothing to paint is not an error, but say why (first run, empty folder).
if [ -z "$pic" ]; then
    report warn no-wallpapers "No wallpapers found in $WPDIR" "put images or videos in $WPDIR"
    exit 0
fi

# ---------------------------------------------------------------------------
# skwd readiness (boot race): skwd-walld runs via systemd --wait-for-session,
# so at login the helm IPC socket may lag the shell's first init paint. Wait
# briefly; init failing to reach skwd is a loud, visible error, not a silent
# stale desktop.
# ---------------------------------------------------------------------------
case "$(systemctl --user is-active skwd-walld.service 2>/dev/null || true)" in
    inactive|failed)
        systemctl --user start skwd-walld.service >/dev/null 2>&1 \
            || die service-failed "the skwd-walld service is not running and could not be started" \
                   "systemctl --user status skwd-walld.service"
        ;;
esac
if ! wait_helm; then
    die helm-unreachable "skwd is not answering, wallpaper not painted" "systemctl --user restart skwd-walld.service"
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
    systemctl --user restart skwd-walld.service \
        || die service-failed "the skwd renderer is dead and restarting skwd-walld failed" "systemctl --user status skwd-walld.service"
    wait_helm || die helm-unreachable "skwd did not come back after a restart" "systemctl --user status skwd-walld.service"
fi

# ---------------------------------------------------------------------------
# Animated-wallpaper engine flags (mpvpaper). See is_animated() above.
# NOTE: the old transitionEnable/transitionType/... flags.json keys were only
# ever consumed by the retired awww paint path. skwd owns transitions now
# (per-wallpaper via its own settings), so those keys are dead and are not
# read here anymore.
# ---------------------------------------------------------------------------
# (jq's `//` treats false as missing, so `.flag // true` could never read false.)
V_ENGINE="$(jq -r 'if .wallpaperVideoEngine == false then "false" else "true" end' "$FLAGS_FILE" 2>/dev/null || echo true)"

# ---------------------------------------------------------------------------
# Record the choice (QML Backdrop reads this on every compositor)
# SKIPPED for "restore": the state file already names the real on-screen pick.
# Restore re-applies via skwd from the live state-file pick, which must NOT
# be rewritten (it already names the on-screen pick; restore's job is purely
# to sync skwd to it, never to touch the state file).
# ---------------------------------------------------------------------------
PREV_STATE=""
[ -r "$STATE" ] && PREV_STATE="$(cat "$STATE" 2>/dev/null || true)"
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
SKIP_PAINT=0
if [ "$COMPOSITOR" = "niri" ] && is_animated "$pic"; then
    SKIP_PAINT=1
fi

PAINT_PIC="$pic"
if [ "$CMD" != "restore" ] && [ "$V_ENGINE" != "true" ] && is_animated "$pic"; then
    die video-off "Animated wallpapers are switched off (wallpaperVideoEngine), so this was not painted: $pic" \
        "turn wallpaperVideoEngine back on in flags.json"
fi
if [ "$SKIP_PAINT" != "1" ]; then
    skwd-helm apply "$pic" || {
        # Do not leave the state file naming a wallpaper that was never painted.
        if [ "$CMD" != "restore" ]; then
            if [ -n "$PREV_STATE" ]; then printf '%s\n' "$PREV_STATE" > "$STATE"; else rm -f "$STATE"; fi
        fi
        die apply-failed "skwd could not apply this wallpaper: $pic" "try another file, or check: journalctl --user -u skwd-walld"
    }
    # Post-apply verification...
    _renderer_ok() {
        local i
        for i in $(seq 1 6); do
            renderer_alive && return 0
            sleep 0.5
        done
        return 1
    }
    _renderer_ok || { WARNED=1; report warn renderer-dead "skwd accepted the wallpaper but no renderer process came up; the screen may be blank" "systemctl --user restart skwd-walld.service"; }
fi
# (A `hyprctl reload` used to follow the paint, left over from the retired awww
# engine. Nothing in the Hyprland config reads anything the paint changes, and
# it reloaded the whole config on every wallpaper change, so it is gone.)

# ---------------------------------------------------------------------------
# Single color writer (init/set/random only). Restore never runs the color
# pipeline on purpose: the on-screen wallpaper hasn't changed (we're just
# re-syncing skwd to the pick already on screen), so the palette stays
# correct and we avoid re-triggering wallust / reload storms.
# ---------------------------------------------------------------------------
# Static palette mode pins the palette; never re-derive colors from the wallpaper.
[ "${WARNED:-0}" = 1 ] || report ok "" "" ""
PALETTE_MODE="$(jq -r '.paletteMode // "dynamic"' "$FLAGS_FILE" 2>/dev/null || echo dynamic)"
if [ "$CMD" != "restore" ] && [ "$PALETTE_MODE" = "dynamic" ]; then
    bash "$SCRIPTS_DIR/after-wall.sh" "dynamic" "$PAINT_PIC" >/dev/null 2>&1 || true
fi
