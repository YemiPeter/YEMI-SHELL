#!/usr/bin/env bash
# shell-env/setup.sh: wire the rice's shell additions into bash and zsh without taking over your rc files.
#
#   shell-env/setup.sh              add (or refresh) one marked block in ~/.bashrc and ~/.zshrc
#   shell-env/setup.sh --dry-run    show what would change, change nothing
#   shell-env/setup.sh --remove     take the block out again
#
# The block only sources shell-env/bash.sh or shell-env/zsh.zsh from this repo. Everything else in your rc
# files is left exactly as it is. Safe to run again; the first change to a file keeps a copy next to it
# (~/.bashrc.yemi-bak). ~/.zshrc is only touched if zsh is installed or the file already exists, and
# ~/.p10k.zsh is only created when missing. Fish needs nothing here: fish/ is its config directory.
set -uo pipefail

DRY=0; REMOVE=0
for a in "$@"; do
    case "$a" in
        --dry-run) DRY=1 ;;
        --remove)  REMOVE=1 ;;
        -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "shell-env/setup.sh: unknown argument: $a" >&2; exit 2 ;;
    esac
done

DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BEGIN='# >>> yemi-shell >>>'
END='# <<< yemi-shell <<<'

say() { printf 'shell-env: %s\n' "$*"; }

# block_for <snippet path>: the text we keep between the markers
block_for() {
    printf '%s\n' "$BEGIN"
    printf '# Managed by YEMI-Shell (shell-env/setup.sh). Edit %s, not this block. Remove with: setup.sh --remove\n' "$1"
    printf '[ -r "%s" ] && . "%s"\n' "$1" "$1"
    printf '%s\n' "$END"
}

# strip_block <file>: the file's text without our block
strip_block() { sed "/^$(printf '%s' "$BEGIN" | sed 's/[][\.*^$/]/\\&/g')\$/,/^$(printf '%s' "$END" | sed 's/[][\.*^$/]/\\&/g')\$/d" "$1"; }

# apply <rc file> <snippet path>
apply() {
    local rc="$1" snippet="$2" cur new
    cur=""; [ -f "$rc" ] && cur="$(cat "$rc")"
    if [ "$REMOVE" = 1 ]; then
        [ -f "$rc" ] || return 0
        grep -qF "$BEGIN" "$rc" || { say "$rc: nothing to remove"; return 0; }
        new="$(strip_block "$rc")"
        say "$rc: removing the YEMI-Shell block"
    else
        new="$cur"
        grep -qF "$BEGIN" "$rc" 2>/dev/null && new="$(strip_block "$rc")"
        # keep one blank line between the user's text and our block
        [ -n "$new" ] && new="$new"$'\n\n'
        new="$new$(block_for "$snippet")"
        if [ "$new" = "$cur" ]; then say "$rc: already up to date"; return 0; fi
        say "$rc: adding/refreshing the YEMI-Shell block (sources $snippet)"
    fi
    [ "$DRY" = 1 ] && return 0
    if [ -f "$rc" ] && [ ! -e "$rc.yemi-bak" ]; then cp -p "$rc" "$rc.yemi-bak"; fi
    # write through the existing file so its mode and ownership stay as they were
    printf '%s\n' "$new" > "$rc"
}

apply "$HOME/.bashrc" "$DIR/bash.sh"

if command -v zsh >/dev/null 2>&1 || [ -f "$HOME/.zshrc" ]; then
    apply "$HOME/.zshrc" "$DIR/zsh.zsh"
    if [ "$REMOVE" = 0 ] && [ ! -e "$HOME/.p10k.zsh" ]; then
        say "~/.p10k.zsh: creating it from shell-env/p10k.zsh"
        [ "$DRY" = 1 ] || cp "$DIR/p10k.zsh" "$HOME/.p10k.zsh"
    fi
fi
exit 0
