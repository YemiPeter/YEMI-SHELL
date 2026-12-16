#!/usr/bin/env bash
# wallpaper-health.sh: is the wallpaper stack (skwd) installed, running and
# set up the way this shell expects? Read-only; safe to run any time.
#
#   wallpaper-health.sh            human-readable report
#   wallpaper-health.sh --json     same, as a JSON array
#
# Each check prints  <level> <code> <message> -- <how to fix>
# with level ok | warn | fail. Exit status: 0 no failures, 1 at least one fail.
# Also used by the Wallpaper screen and (later) the doctor script.

set -u

JSON=0
[ "${1:-}" = "--json" ] && JSON=1

WPDIR="${RICE_WALLPAPERS:-$HOME/Pictures/Wallpapers}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper"
SKWD_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/skwd-wall-v2/config.json"
SOCK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/skwd-wall-v2/wall.sock"
UNIT="skwd-walld.service"
INSTALL_HINT="install skwd: paru -S skwd-deck-bin skwd-wall-v2-bin skwd-paper-bin"

results=()
fails=0
add() {   # level code message hint
    results+=("$1"$'\t'"$2"$'\t'"$3"$'\t'"$4")
    if [ "$1" = fail ]; then fails=$((fails + 1)); fi
}
have() { command -v "$1" >/dev/null 2>&1; }

# ── skwd programs ────────────────────────────────────────────────────────────
if have skwd-helm; then add ok skwd-helm "skwd-helm found" ""
else add fail skwd-missing "skwd-helm is not installed" "$INSTALL_HINT"; fi
if have skwd-walld; then add ok skwd-walld "skwd-walld found" ""
else add fail skwd-missing "skwd-walld is not installed" "$INSTALL_HINT"; fi

# ── the daemon ───────────────────────────────────────────────────────────────
if have systemctl; then
    en="$(systemctl --user is-enabled "$UNIT" 2>/dev/null || true)"
    st="$(systemctl --user is-active "$UNIT" 2>/dev/null || true)"
    case "$en" in
        enabled|static|alias) add ok service-enabled "$UNIT is enabled" "" ;;
        *) add warn service-disabled "$UNIT is not enabled, so it will not start at login" "systemctl --user enable --now $UNIT" ;;
    esac
    case "$st" in
        active) add ok service-active "$UNIT is running" "" ;;
        activating) add warn service-starting "$UNIT is still starting (it can take about a minute at login)" "wait, then check again" ;;
        *) add fail service-inactive "$UNIT is not running ($st)" "systemctl --user start $UNIT" ;;
    esac
else
    add warn no-systemd "systemctl not found, cannot check the skwd service" ""
fi

# ── can the shell talk to it, is anything on screen ──────────────────────────
if have skwd-helm; then
    if [ -S "$SOCK" ] && timeout 4 skwd-helm current >/dev/null 2>&1; then
        add ok helm-ipc "skwd answers on its IPC socket" ""
    else
        add fail helm-unreachable "skwd does not answer on its IPC socket" "systemctl --user restart $UNIT"
    fi
fi
alive=0
for name in skwd-wall-still skwd-wall-vk; do
    for pid in $(pgrep -x "$name" 2>/dev/null || true); do
        case "$(ps -o stat= -p "$pid" 2>/dev/null)" in Z*) continue ;; ?*) alive=1 ;; esac
    done
done
if [ "$alive" = 1 ]; then add ok renderer "a skwd renderer is running" ""
else add warn renderer-dead "no skwd renderer process is running, the screen may be blank" "set a wallpaper, or: systemctl --user restart $UNIT"; fi

# ── wallpapers and state ─────────────────────────────────────────────────────
if [ ! -d "$WPDIR" ]; then
    add warn no-wallpaper-dir "wallpaper folder $WPDIR does not exist" "mkdir -p '$WPDIR' and put images in it"
else
    n="$(find "$WPDIR" -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \) 2>/dev/null | head -n 1000 | wc -l)"
    if [ "$n" -gt 0 ]; then add ok wallpapers "wallpaper folder has images" ""
    else add warn no-wallpapers "wallpaper folder $WPDIR is empty" "put images or videos in $WPDIR"; fi
fi
if [ -r "$STATE" ]; then
    cur="$(cat "$STATE" 2>/dev/null)"
    if [ -n "$cur" ] && [ ! -f "$cur" ]; then
        add warn stale-state "the saved wallpaper no longer exists: $cur" "pick a new wallpaper"
    fi
fi

# ── this shell's integration with skwd ───────────────────────────────────────
if [ -f "$SKWD_CFG" ] && have jq; then
    auth="$(jq -r '.theme.authority // ""' "$SKWD_CFG" 2>/dev/null)"
    pol="$(jq -r '.theme.policy // ""' "$SKWD_CFG" 2>/dev/null)"
    if [ "$auth" = external ] && [ "$pol" = off ]; then
        add ok skwd-theme "skwd leaves colours to this shell" ""
    else
        add warn skwd-theme "skwd is set to colour the desktop itself and will fight the shell palette" "copy skwd-wall-v2/config.json from the repo (theme.authority external, theme.policy off)"
    fi
elif [ ! -f "$SKWD_CFG" ]; then
    add warn skwd-config "no skwd config at $SKWD_CFG" "copy skwd-wall-v2/config.json from the repo"
fi

# ── tools the wallpaper pipeline calls ───────────────────────────────────────
if have jq; then add ok jq "jq found" ""
else add fail jq-missing "jq is not installed (flags and colours need it)" "sudo pacman -S jq"; fi
if have magick; then add ok imagemagick "ImageMagick found" ""
else add fail imagemagick-missing "ImageMagick is not installed (colour extraction and thumbnails need it)" "sudo pacman -S imagemagick"; fi
have ffmpeg || add warn ffmpeg-missing "ffmpeg not found: colours from video wallpapers will not work" "sudo pacman -S ffmpeg"

# ── output ───────────────────────────────────────────────────────────────────
if [ "$JSON" = 1 ]; then
    if have jq; then
        printf '%s\n' "${results[@]}" | jq -R -s -c 'split("\n") | map(select(length>0) | split("\t") | {level:.[0], code:.[1], message:.[2], hint:.[3]})'
    else
        echo "[]"
    fi
else
    for r in "${results[@]}"; do
        IFS=$'\t' read -r lv code msg hint <<<"$r"
        mark="ok  "; [ "$lv" = warn ] && mark="WARN"; [ "$lv" = fail ] && mark="FAIL"
        if [ -n "$hint" ]; then printf '%s %s -- %s\n' "$mark" "$msg" "$hint"; else printf '%s %s\n' "$mark" "$msg"; fi
    done
fi
[ "$fails" -eq 0 ]
