#!/usr/bin/env bash
# config-backup.sh: backups for the compositor config files the Settings
# screens edit in place (Hyprland Lua, hypridle.conf, Niri KDL).
#
#   config-backup.sh backup  <file>            copy <file> aside if it changed
#   config-backup.sh undo    <file>            restore the newest backup that differs
#   config-backup.sh restore <file> original   restore the very first copy ever taken
#   config-backup.sh list    <file>            show what exists
#
# Layout: $XDG_STATE_HOME/quickshell/config-backups/<key>/
#   original.bak        first copy of the file, never pruned or overwritten
#   <timestamp>.bak     one per change, newest 20 kept
# <key> is the path relative to $RICE_HOME with "/" turned into "__".
#
# Backups are taken when a Settings screen opens, BEFORE any edit, so callers
# that write a file and reload at once are never delayed. "undo" first saves
# the current file, so it can itself be undone (a second undo is a redo).
#
# Exit: 0 ok, 1 usage/IO error, 2 nothing to restore.

set -u

RICE="${RICE_HOME:-$HOME/.config}"
ROOT="${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/config-backups"
KEEP=20

cmd="${1:-}"
file="${2:-}"
[ -n "$cmd" ] && [ -n "$file" ] || { sed -n '2,15p' "$0" | sed 's/^# \{0,1\}//' >&2; exit 1; }

case "$file" in
    "$RICE"/*) key="${file#"$RICE"/}" ;;
    *)         key="${file#/}" ;;
esac
key="${key//\//__}"
dir="$ROOT/$key"

stamp() { date +%Y%m%d-%H%M%S-%N; }

# Newest-first list of timestamped backups.
backups() { ls -1 "$dir" 2>/dev/null | grep -E '^[0-9]{8}-[0-9]{6}-[0-9]+\.bak$' | sort -r; }

# Replace $file with $1 atomically, keeping its mode.
put_back() {
    local src="$1" tmp
    tmp="$(mktemp "$file.XXXXXX")" || return 1
    if cp -p "$src" "$tmp" && mv -f "$tmp" "$file"; then return 0; fi
    rm -f "$tmp"; return 1
}

save_current() {
    [ -f "$file" ] || return 0
    mkdir -p "$dir" || return 1
    [ -f "$dir/original.bak" ] || cp -p "$file" "$dir/original.bak" || return 1
    local newest
    newest="$(backups | head -n1)"
    if [ -n "$newest" ] && cmp -s "$file" "$dir/$newest"; then return 0; fi
    cp -p "$file" "$dir/$(stamp).bak" || return 1
    backups | tail -n +$((KEEP + 1)) | while read -r old; do rm -f "$dir/$old"; done
    return 0
}

case "$cmd" in
    backup)
        save_current || { echo "config-backup: cannot back up $file" >&2; exit 1; }
        ;;
    undo)
        [ -f "$file" ] || { echo "config-backup: $file does not exist" >&2; exit 1; }
        target=""
        for b in $(backups); do
            if ! cmp -s "$file" "$dir/$b"; then target="$dir/$b"; break; fi
        done
        [ -n "$target" ] || { echo "config-backup: no earlier version of $key" >&2; exit 2; }
        save_current || exit 1
        put_back "$target" || { echo "config-backup: restore failed" >&2; exit 1; }
        echo "restored $key from $(basename "$target")"
        ;;
    restore)
        [ "${3:-}" = "original" ] || { echo "config-backup: only 'restore <file> original' is supported" >&2; exit 1; }
        [ -f "$dir/original.bak" ] || { echo "config-backup: no original copy of $key" >&2; exit 2; }
        save_current || exit 1
        put_back "$dir/original.bak" || { echo "config-backup: restore failed" >&2; exit 1; }
        echo "restored $key to its original"
        ;;
    list)
        if [ -f "$dir/original.bak" ]; then
            echo "original  $(date -r "$dir/original.bak" '+%F %T')"
            for b in $(backups); do echo "$b  $(date -r "$dir/$b" '+%F %T')"; done
        else
            echo "no backups for $key"
        fi
        ;;
    *)
        echo "config-backup: unknown command '$cmd'" >&2; exit 1 ;;
esac
