#!/usr/bin/env bash
# apply-update.sh: move the installed repo to the newest release tag.
#
# Fast-forwards the current branch to the newest v* tag (never to a newer
# untagged main) and refuses if that is not a fast-forward, so local commits
# and edits are never overwritten.
#
# Output (one line):
#   updated <tag>                            repo is the live config; reload next
#   updated-not-installed <tag> <repo-dir>   repo is a separate clone; run its install.sh
#   current <tag>                            already at or past the newest tag
# Exit: 0 ok, 1 failure (reason on stderr), 2 no repo.

set -u
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(bash "$here/check-update.sh" repo)" || exit 2

git -C "$repo" fetch --tags --quiet origin 2>/dev/null || { echo "could not reach origin" >&2; exit 1; }
tag="$(git -C "$repo" -c versionsort.suffix=- tag -l 'v*' --sort=-v:refname | head -n1)"
[ -n "$tag" ] || { echo "no release tags found" >&2; exit 1; }

if git -C "$repo" merge-base --is-ancestor "$tag" HEAD 2>/dev/null; then
    echo "current $tag"; exit 0
fi
err="$(git -C "$repo" merge --ff-only "$tag" 2>&1 >/dev/null)" || {
    echo "cannot fast-forward to $tag: $(printf '%s' "$err" | head -n1)" >&2; exit 1; }

rice="${RICE_HOME:-$HOME/.config}"
if [ "$repo" = "$rice" ]; then
    echo "updated $tag"
else
    echo "updated-not-installed $tag $repo"
fi
