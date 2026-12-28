#!/usr/bin/env bash
# Keeps one copied thing (it comes in on stdin) for the island's Clipboard card.   clip-record.sh text|image
# Named by its content, so copying the same thing twice only moves it to the top. The newest 60 are kept.
dir="$HOME/.cache/quickshell/spotlight_clip"
mkdir -p "$dir"
case "$1" in text) ext=txt ;; image) ext=png ;; *) exit 2 ;; esac
tmp="$dir/.$$.tmp"
trap 'rm -f "$tmp"' EXIT
if [ "$ext" = txt ]; then printf '%s' "$(cat)" > "$tmp"; else cat > "$tmp"; fi
[ -s "$tmp" ] || exit 0
f="$dir/$(sha1sum < "$tmp" | cut -d' ' -f1).$ext"
if [ -f "$f" ]; then touch "$f"; else mv "$tmp" "$f"; fi
ls -t "$dir" | tail -n +61 | while IFS= read -r old; do rm -f "$dir/$old"; done
