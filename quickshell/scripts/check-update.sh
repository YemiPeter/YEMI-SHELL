#!/usr/bin/env bash
# check-update.sh: release-tag based update check for the Updates screen.
#
#   check-update.sh version   "<describe> <date>" of the installed version
#   check-update.sh check     compare with the newest release tag on origin
#   check-update.sh repo      print the repo directory being used
#
# check output (one line):  up-to-date <tag> | update-available <tag> | no-tags
# Exit: 0 ok, 1 could not reach origin, 2 no git repo found.
#
# The repo is, in order: $RICE_REPO, $RICE_HOME (default ~/.config) when it is
# itself a git checkout, then ~/YEMI-SHELL. Releases are tags matching v*;
# prereleases (v1.0.0-beta.1) sort before their release (v1.0.0).

set -u

find_repo() {
    if [ -n "${RICE_REPO:-}" ]; then printf '%s' "$RICE_REPO"; return; fi
    local rice="${RICE_HOME:-$HOME/.config}"
    if [ "$(git -C "$rice" rev-parse --show-toplevel 2>/dev/null)" = "$rice" ]; then
        printf '%s' "$rice"; return
    fi
    [ -e "$HOME/YEMI-SHELL/.git" ] && printf '%s' "$HOME/YEMI-SHELL"
}

repo="$(find_repo)"
[ -n "$repo" ] && git -C "$repo" rev-parse --git-dir >/dev/null 2>&1 || { echo "no git repository found" >&2; exit 2; }

latest_tag() {
    git -C "$repo" -c versionsort.suffix=- tag -l 'v*' --sort=-v:refname | head -n1
}

case "${1:-check}" in
    repo) printf '%s\n' "$repo" ;;
    version)
        d="$(git -C "$repo" describe --tags --always 2>/dev/null)"
        printf '%s %s\n' "$d" "$(git -C "$repo" log -1 --format=%cs 2>/dev/null)"
        ;;
    check)
        git -C "$repo" fetch --tags --quiet origin 2>/dev/null || exit 1
        tag="$(latest_tag)"
        [ -n "$tag" ] || { echo "no-tags"; exit 0; }
        # Installed version already contains the newest release: up to date, even
        # when HEAD is ahead of it (development checkout).
        if git -C "$repo" merge-base --is-ancestor "$tag" HEAD 2>/dev/null; then
            echo "up-to-date $tag"
        else
            echo "update-available $tag"
        fi
        ;;
    *) echo "usage: check-update.sh version|check|repo" >&2; exit 1 ;;
esac
