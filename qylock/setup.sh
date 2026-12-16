#!/usr/bin/env bash
# qylock/setup.sh: idempotent setup of the pinned, patched qylock lock screen.
#
#   qylock/setup.sh               apply everything (checkout, pin, patches, links, default theme)
#   qylock/setup.sh --dry-run     print what would be done, change nothing
#   qylock/setup.sh --check       change nothing; exit 0 if already in the desired state, else 1
#
# The pin (upstream URL + full commit) is in qylock/PIN, the owner's changes on top of that commit are
# the *.patch files in qylock/patches/. QYLOCK_URL, QYLOCK_COMMIT and QYLOCK_DIR in the environment
# override the pin file and the checkout location (used by the tests).
#
# The checkout is left with the patches applied in the working tree. That is not "dirty" for this
# script: only changes to files the patches do not touch count, and those make it stop.
set -uo pipefail

DRY_RUN=0
CHECK=0
for arg in "$@"; do
    case "$arg" in
        --dry-run) DRY_RUN=1 ;;
        --check)   CHECK=1 ;;
        -h|--help) echo "Usage: $0 [--dry-run] [--check]"; exit 0 ;;
        *) echo "qylock/setup.sh: unknown argument: $arg" >&2; exit 2 ;;
    esac
done

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
PIN_FILE="${QYLOCK_PIN_FILE:-$SCRIPT_DIR/PIN}"
PATCHES_DIR="${QYLOCK_PATCHES_DIR:-$SCRIPT_DIR/patches}"

env_url="${QYLOCK_URL:-}"
env_commit="${QYLOCK_COMMIT:-}"
if [ ! -f "$PIN_FILE" ]; then
    echo "qylock/setup.sh: $PIN_FILE not found" >&2
    exit 1
fi
# shellcheck disable=SC1090
. "$PIN_FILE"
[ -n "$env_url" ] && QYLOCK_URL="$env_url"
[ -n "$env_commit" ] && QYLOCK_COMMIT="$env_commit"
: "${QYLOCK_URL:?QYLOCK_URL not set in $PIN_FILE}"
: "${QYLOCK_COMMIT:?QYLOCK_COMMIT not set in $PIN_FILE}"

if [ -z "${QYLOCK_DIR:-}" ]; then
    if [ -d "$HOME/YEMI-SHELL/qylock/quickshell-lockscreen" ]; then
        QYLOCK_DIR="$HOME/YEMI-SHELL/qylock"
    else
        QYLOCK_DIR="$HOME/.local/share/yemi-shell/vendor/qylock"
    fi
fi
LOCK_TARGET="${LOCKSCREEN_LINK:-$HOME/.local/share/quickshell-lockscreen}"
THEME_FILE="$HOME/.config/qylock/theme"

say() { printf 'qylock: %s\n' "$*"; }
die() { printf 'qylock/setup.sh: %s\n' "$*" >&2; exit 1; }
run() {
    if [ "$DRY_RUN" = 1 ]; then printf 'dry-run: %s\n' "$*"; else "$@"; fi
}
git_q() { git -C "$QYLOCK_DIR" "$@"; }

patch_list() { find "$PATCHES_DIR" -maxdepth 1 -name '*.patch' -print 2>/dev/null | LC_ALL=C sort; }
patch_applied() { git_q apply --reverse --check "$1" >/dev/null 2>&1; }
patch_applicable() { git_q apply --check "$1" >/dev/null 2>&1; }

# Files the patches are allowed to change.
patch_files() {
    local p
    while IFS= read -r p; do
        git_q apply --numstat "$p" 2>/dev/null | awk -F'\t' '{print $3}'
    done < <(patch_list)
}

# Paths changed in the working tree that no patch accounts for.
dirty_outside_patches() {
    local allowed changed
    allowed="$(patch_files | LC_ALL=C sort -u)"
    changed="$({ git_q diff --name-only; git_q diff --cached --name-only; git_q ls-files --others --exclude-standard; } | LC_ALL=C sort -u)"
    # The owner's old checkout carries one extra .gitignore line for our symlink; that is not a real change.
    if printf '%s\n' "$changed" | grep -qxF '.gitignore'; then
        local extra
        extra="$(git_q diff -- .gitignore | grep -E '^[+-][^+-]' | grep -vxF '+quickshell-lockscreen/themes_link' || true)"
        [ -z "$extra" ] && changed="$(printf '%s\n' "$changed" | grep -vxF '.gitignore')"
    fi
    [ -z "$changed" ] && return 0
    LC_ALL=C comm -23 <(printf '%s\n' "$changed") <(printf '%s\n' "$allowed")
}

head_commit() { git_q rev-parse HEAD 2>/dev/null || true; }
have_commit() { git_q cat-file -e "$QYLOCK_COMMIT^{commit}" 2>/dev/null; }

# ── 1. a checkout exists ──────────────────────────────────────────────────────
ensure_repo() {
    [ -d "$QYLOCK_DIR/.git" ] && return 0
    [ "$CHECK" = 1 ] && return 1
    if [ -e "$QYLOCK_DIR" ] && [ -n "$(ls -A "$QYLOCK_DIR" 2>/dev/null)" ]; then
        die "$QYLOCK_DIR exists but is not a git checkout; move it away or set QYLOCK_DIR"
    fi
    command -v git >/dev/null 2>&1 || die "git is required"
    say "fetching $QYLOCK_URL at ${QYLOCK_COMMIT:0:7}"
    run mkdir -p "$QYLOCK_DIR"
    run git -C "$QYLOCK_DIR" init --quiet
    run git -C "$QYLOCK_DIR" remote add origin "$QYLOCK_URL"
    # Fetching one commit by id is much smaller than a full clone; fall back to the full history if the
    # server does not allow it.
    if [ "$DRY_RUN" = 0 ]; then
        git_q fetch --quiet --depth 1 origin "$QYLOCK_COMMIT" 2>/dev/null || git_q fetch --quiet origin \
            || die "could not fetch $QYLOCK_URL"
    fi
}

# ── 2. the checkout is at the pinned commit, with nothing else changed ────────
ensure_commit() {
    if [ "$DRY_RUN" = 1 ] && [ ! -d "$QYLOCK_DIR/.git" ]; then say "would check out ${QYLOCK_COMMIT:0:7}"; return 0; fi
    local remote dirty
    remote="$(git_q remote get-url origin 2>/dev/null || true)"
    if [ "$remote" != "$QYLOCK_URL" ]; then
        [ "$CHECK" = 1 ] && return 1
        die "$QYLOCK_DIR is a checkout of '$remote', not $QYLOCK_URL"
    fi
    dirty="$(dirty_outside_patches)"
    if [ -n "$dirty" ]; then
        [ "$CHECK" = 1 ] && return 1
        printf 'qylock/setup.sh: refusing to touch a checkout with local changes outside the tracked patches (%s):\n' "$QYLOCK_DIR" >&2
        printf '%s\n' "$dirty" | sed 's/^/  /' >&2
        die "commit or revert them, then run again"
    fi
    [ "$(head_commit)" = "$QYLOCK_COMMIT" ] && return 0
    [ "$CHECK" = 1 ] && return 1
    # Moving to another commit: take our patches off first so the checkout is clean.
    local p
    while IFS= read -r p; do
        if patch_applied "$p"; then run git_q apply --reverse "$p"; fi
    done < <(patch_list)
    have_commit || run git_q fetch --quiet origin || die "could not fetch $QYLOCK_URL"
    run git_q checkout --quiet "$QYLOCK_COMMIT" || die "could not check out $QYLOCK_COMMIT"
}

# ── 3. patches ────────────────────────────────────────────────────────────────
apply_patches() {
    if [ "$DRY_RUN" = 1 ] && [ ! -d "$QYLOCK_DIR/.git" ]; then say "would apply $(patch_list | wc -l) patches"; return 0; fi
    local p bad=0
    while IFS= read -r p; do
        if patch_applied "$p"; then
            if [ "$CHECK" = 0 ]; then say "patch already applied: $(basename "$p")"; fi
        elif [ "$CHECK" = 1 ]; then
            bad=1
        elif patch_applicable "$p"; then
            run git_q apply "$p"
            say "applied $(basename "$p")"
        else
            printf 'qylock/setup.sh: %s does not apply to %s\n' "$(basename "$p")" "${QYLOCK_COMMIT:0:7}" >&2
            bad=1
        fi
    done < <(patch_list)
    return "$bad"
}

# ── 4. links and the default theme ────────────────────────────────────────────
ensure_links() {
    local ls_dir="$QYLOCK_DIR/quickshell-lockscreen"
    if [ "$CHECK" = 1 ]; then
        [ "$(readlink "$LOCK_TARGET" 2>/dev/null)" = "$ls_dir" ] || return 1
        [ "$(readlink "$ls_dir/themes_link" 2>/dev/null)" = "../themes" ] || return 1
        return 0
    fi
    if [ -e "$LOCK_TARGET" ] && [ ! -L "$LOCK_TARGET" ]; then
        say "replacing the old copied lock screen at $LOCK_TARGET with a link"
        run rm -rf "$LOCK_TARGET"
    fi
    run mkdir -p "$(dirname "$LOCK_TARGET")"
    # The themes_link symlink is ours, not upstream's; keep it out of "git status".
    if [ "$DRY_RUN" = 0 ] && [ -d "$QYLOCK_DIR/.git" ]; then
        mkdir -p "$QYLOCK_DIR/.git/info"
        grep -qxF 'quickshell-lockscreen/themes_link' "$QYLOCK_DIR/.git/info/exclude" 2>/dev/null \
            || echo 'quickshell-lockscreen/themes_link' >> "$QYLOCK_DIR/.git/info/exclude"
    fi
    run ln -sfn "$ls_dir" "$LOCK_TARGET"
    run ln -sfn ../themes "$ls_dir/themes_link"
    run chmod +x "$ls_dir/lock.sh"
}

seed_theme() {
    if [ "$CHECK" = 1 ]; then [ -s "$THEME_FILE" ]; return; fi
    run mkdir -p "$(dirname "$THEME_FILE")"
    if [ ! -s "$THEME_FILE" ]; then
        if [ "$DRY_RUN" = 1 ]; then echo "dry-run: write default theme to $THEME_FILE"
        else echo "pixel-rainyroom" > "$THEME_FILE"; fi
    fi
}

# ── main ──────────────────────────────────────────────────────────────────────
status=0
if [ "$CHECK" = 1 ]; then
    { ensure_repo && ensure_commit && apply_patches && ensure_links && seed_theme; } || status=1
    if [ "$status" = 0 ]; then say "up to date (${QYLOCK_COMMIT:0:7}, patches applied)"
    else say "not in the desired state; run: bash $SCRIPT_DIR/setup.sh"; fi
    exit "$status"
fi

ensure_repo
ensure_commit
apply_patches || status=1
ensure_links
seed_theme
if [ "$status" = 0 ] && [ "$DRY_RUN" = 0 ]; then say "ready: $LOCK_TARGET -> $QYLOCK_DIR/quickshell-lockscreen"; fi
exit "$status"
