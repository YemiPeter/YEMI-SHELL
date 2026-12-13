#!/bin/bash
# after-wall.sh — SINGLE WRITER of colors.json
# Usage: after-wall.sh <mood> [wallpaper-path]
#
# Uses the dominance engine to write ~/.cache/yemi-shell/colors.json in the
# v2 schema (version, generator, wallpaper, seed, scheme_type, dark.{24}, light.{24})
# then fans it out to every app registered in theme-targets.py.
# (The old wallcolors.py pipeline behind YEMI_LEGACY_COLORS=1 was removed in B2.)

set -euo pipefail

MOOD="${1:-dark}"
WALL_PATH="${2:-}"
SCRIPTS="$(cd "$(dirname "$0")" && pwd)"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell"
FLAGS_FILE="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/flags.json"

# Derive mode from flags.json if not forced
PMODE="$(jq -r '.paletteMode // "dynamic"' "$FLAGS_FILE" 2>/dev/null || echo dynamic)"

# Resolve the wallpaper (either forced, or the state file).
resolve_wallpaper() {
    local wp="$WALL_PATH"
    if [ -z "$wp" ]; then
        wp="$(cat "${XDG_STATE_HOME:-$HOME/.local/state}/quickshell-wallpaper" 2>/dev/null || true)"
    fi
    if [ ! -f "$wp" ]; then
        echo "[yemi-shell] no wallpaper found (required for dynamic mode)" >&2
        exit 1
    fi
    printf '%s' "$wp"
}

# Static palette mode pins the palette; do not re-derive from the wallpaper.
if [ "$PMODE" = "static" ]; then
    echo "[after-wall.sh] static palette mode — skipping color derivation"
    qs ipc call wallpaper reload 2>/dev/null || true
    exit 0
fi
WALL_PATH="${2:-}"
if [ -z "$WALL_PATH" ]; then
    WALL_PATH="$(resolve_wallpaper)"
fi
mkdir -p "$CACHE"

# Run the dominance engine once — it emits BOTH dark and light in one call,
# so color derivation and dark/light emission happen in a single capture.
ENGINE_JSON="$(python3 "$SCRIPTS/dominance-engine.py" "$WALL_PATH" 2>/dev/null || true)"

if [ -z "$ENGINE_JSON" ]; then
    echo "[yemi-shell] dominance engine failed to produce a color scheme" >&2
    exit 1
fi

# -------------------------------------------------------------------------
# Write colors.json v2 ATOMICALLY (.tmp → cat > target) so QML never reads a
# half file and the inode stays stable for FileView live-reload.
# -------------------------------------------------------------------------
printf '%s' "$ENGINE_JSON" > "$CACHE/colors.json.tmp"
cat "$CACHE/colors.json.tmp" > "$CACHE/colors.json" && rm "$CACHE/colors.json.tmp"

# Fan the palette out to every themed app (kitty, ghostty, fastfetch,
# Hyprland borders, ...). The registry lives in theme-targets.py.
python3 "$SCRIPTS/theme-targets.py" || true

# Debug logging: report file state before IPC, call IPC without hiding errors,
# and report exit code after so we can trace failures in the IPC roundtrip.
echo "[after-wall.sh] About to call IPC reload"

# Force the shell's Backdrop to re-read the state file (inotify can miss
# rapid/atomic rewrites, leaving it stuck on the previous wallpaper).
qs ipc call wallpaper reload 2>/dev/null || true

# Signal quickshell to re-read (registered target, not the dead matugenReload)
# NOTE: intentionally not redirecting stderr/stdout or swallowing errors so we
# can see failures during diagnosis.
qs ipc call colors reload
echo "[after-wall.sh] IPC call completed with exit code: $?"
