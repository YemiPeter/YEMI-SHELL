#!/usr/bin/env bash
# The Mac style's files came from Quickintosh and kept their folders under its name until 2026-12-28. Now they are
# YEMI SHELL's. This copies what the user has saved to the new folders (once; a file that is already there is never
# touched, and the old folders are left alone) and renames the saved desktop style in flags.json.
# run-shell.sh and start-shell.sh run it just before the shell starts.
set -u
old=quickintosh new=yemi-shell
state="${XDG_STATE_HOME:-$HOME/.local/state}"

for base in "${XDG_CONFIG_HOME:-$HOME/.config}" "$state" "${XDG_CACHE_HOME:-$HOME/.cache}" "${XDG_DATA_HOME:-$HOME/.local/share}"; do
    [ -d "$base/$old" ] && [ ! -e "$base/$new/.from-$old" ] || continue
    mkdir -p "$base/$new" || continue
    # --update=none: never over a file that is already there.
    cp -a --update=none "$base/$old/." "$base/$new/" && touch "$base/$new/.from-$old"
done

flags="$state/quickshell/flags.json"
# ($new too: the Mac tile in Settings saved that until 2026-12-29)
if grep -qE "\"barStyle\": *\"($old|$new)\"" "$flags" 2>/dev/null; then
    tmp="$(mktemp "$flags.XXXXXX")" && sed -E "s/(\"barStyle\": *)\"($old|$new)\"/\1\"mac\"/" "$flags" > "$tmp" \
        && chmod --reference="$flags" "$tmp" && mv "$tmp" "$flags"
fi
exit 0
