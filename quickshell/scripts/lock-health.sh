#!/usr/bin/env bash
# lock-health.sh: is the lock/login screen stack set up the way this shell expects?
# Read-only; safe to run any time; never needs root, never runs sudo.
#
#   lock-health.sh            human-readable report
#   lock-health.sh --json     same, as a JSON array
#
# Each check prints  <level> <code> <message> -- <how to fix>
# with level ok | warn | fail. Exit status: 0 no failures, 1 at least one fail.
#
set -u

JSON=0
[ "${1:-}" = "--json" ] && JSON=1

# ── overridable roots (for tests) ─────────────────────────────────────────────
RICE="${RICE_HOME:-$HOME/.config}"
PIN_FILE="${QYLOCK_PIN_FILE:-$RICE/qylock/PIN}"
PATCHES_DIR="${QYLOCK_PATCHES_DIR:-$RICE/qylock/patches}"
SETUP="$RICE/qylock/setup.sh"
LOCKSCREEN_LINK="${LOCKSCREEN_LINK:-$HOME/.local/share/quickshell-lockscreen}"
SDDM_DEFAULT_ROOT="${SDDM_DEFAULT_ROOT:-/usr/lib/sddm/sddm.conf.d}"
SDDM_CONF_ROOT="${SDDM_CONF_ROOT:-/etc/sddm.conf.d}"
SDDM_CONF_FILE="${SDDM_CONF_FILE:-/etc/sddm.conf}"
SDDM_THEME_DIR="${SDDM_THEME_DIR:-/usr/share/sddm/themes}"
# Where the qylock checkout is: explicit, else wherever the live link points, else the usual spots.
if [ -z "${QYLOCK_DIR:-}" ]; then
    if [ -L "$LOCKSCREEN_LINK" ]; then QYLOCK_DIR="$(dirname "$(readlink "$LOCKSCREEN_LINK")")"
    elif [ -d "$HOME/YEMI-SHELL/qylock/.git" ]; then QYLOCK_DIR="$HOME/YEMI-SHELL/qylock"
    else QYLOCK_DIR="$HOME/.local/share/yemi-shell/vendor/qylock"; fi
fi
QYLOCK_COMMIT=""
[ -f "$PIN_FILE" ] && QYLOCK_COMMIT="$(sed -n 's/^QYLOCK_COMMIT="\{0,1\}\([0-9a-f]\{7,40\}\)"\{0,1\}.*$/\1/p' "$PIN_FILE" | head -n 1)"

results=()
fails=0
add() {   # level code message hint
    results+=("$1"$'\t'"$2"$'\t'"$3"$'\t'"$4")
    if [ "$1" = fail ]; then fails=$((fails + 1)); fi
}
have() { command -v "$1" >/dev/null 2>&1; }

# ── 1. quickshell present ─────────────────────────────────────────────────────
if have quickshell; then
    add ok quickshell "quickshell is installed" ""
else
    add fail quickshell-missing "quickshell is not installed" "paru -S quickshell-git"
fi

# ── 2. the lockscreen symlink resolves to a real lock.sh ──────────────────────
if [ -L "$LOCKSCREEN_LINK" ]; then
    link_target="$(readlink "$LOCKSCREEN_LINK")"
    lock_sh="$link_target/lock.sh"
    if [ -x "$lock_sh" ]; then
        add ok lockscreen-link "$LOCKSCREEN_LINK -> $link_target (lock.sh is executable)" ""
    else
        add fail lockscreen-link "$LOCKSCREEN_LINK -> $link_target but lock.sh is not executable" "chmod +x $lock_sh"
    fi
elif [ -e "$LOCKSCREEN_LINK" ]; then
    add fail lockscreen-link "$LOCKSCREEN_LINK exists but is not a symlink" "rm -rf $LOCKSCREEN_LINK && ln -s $QYLOCK_DIR/quickshell-lockscreen $LOCKSCREEN_LINK"
else
    add fail lockscreen-link "$LOCKSCREEN_LINK does not exist" "bash $SETUP"
fi

# ── 3. the checkout is at the pinned commit with our patches (and nothing else) ─
if [ -z "$QYLOCK_COMMIT" ]; then
    add fail qylock-pin "no usable QYLOCK_COMMIT in $PIN_FILE" "restore qylock/PIN from the repo"
elif [ -d "$QYLOCK_DIR/.git" ]; then
    head="$(git -C "$QYLOCK_DIR" rev-parse HEAD 2>/dev/null || true)"
    case "$head" in
        "$QYLOCK_COMMIT"*) add ok qylock-commit "qylock is at the pinned commit ${QYLOCK_COMMIT:0:7}" "" ;;
        *) add warn qylock-commit "qylock is at ${head:0:7}, not the pinned ${QYLOCK_COMMIT:0:7}" "bash $SETUP" ;;
    esac

    # Each tracked patch must be applied; anything else changed in the checkout is a local change.
    missing=""; allowed=""
    for patch in "$PATCHES_DIR"/*.patch; do
        [ -f "$patch" ] || continue
        allowed="$allowed"$'\n'"$(git -C "$QYLOCK_DIR" apply --numstat "$patch" 2>/dev/null | awk -F'\t' '{print $3}')"
        git -C "$QYLOCK_DIR" apply --reverse --check "$patch" >/dev/null 2>&1 || missing="$missing $(basename "$patch")"
    done
    if [ -z "$missing" ]; then
        add ok qylock-patches "our patches are applied" ""
    else
        add warn qylock-patches "patches not applied:$missing" "bash $SETUP"
    fi
    changed="$({ git -C "$QYLOCK_DIR" diff --name-only; git -C "$QYLOCK_DIR" diff --cached --name-only; git -C "$QYLOCK_DIR" ls-files --others --exclude-standard; } | LC_ALL=C sort -u)"
    other="$(printf '%s\n' "$changed" | grep -vxF -f <(printf '%s\n' "$allowed" | grep -v '^$'; echo .gitignore) | grep -v '^$' | head -n 5 | tr '\n' ' ' || true)"
    if [ -n "$other" ]; then
        add warn qylock-dirty "qylock has local changes outside our patches: $other" "revert or commit them, then run: bash $SETUP"
    fi
else
    add warn qylock-missing "qylock checkout not found at $QYLOCK_DIR" "bash $SETUP"
fi

# ── 4. the theme file names a theme that exists under themes/ ─────────────────
THEME_FILE="$HOME/.config/qylock/theme"
if [ -s "$THEME_FILE" ]; then
    theme_name="$(cat "$THEME_FILE" 2>/dev/null | tr -d '[:space:]')"
    if [ -d "$QYLOCK_DIR/themes/$theme_name" ]; then
        add ok qylock-theme "theme '$theme_name' exists in qylock" ""
    else
        add fail qylock-theme "theme '$theme_name' from $THEME_FILE not found under themes/" "edit $THEME_FILE to name an existing theme"
    fi
else
    add warn qylock-theme "$THEME_FILE is missing or empty" "echo pixel-rainyroom > $THEME_FILE"
fi

# ── 5. hypridle's lock_cmd points at hypr/scripts/lock.sh ─────────────────────
HYPRIDLE_CONF="$HOME/.config/hypr/hypridle.conf"
if [ -f "$HYPRIDLE_CONF" ]; then
    if grep -q 'lock_cmd.*hypr/scripts/lock.sh' "$HYPRIDLE_CONF" 2>/dev/null; then
        add ok hypridle-lock "hypridle lock_cmd points at hypr/scripts/lock.sh" ""
    else
        add warn hypridle-lock "hypridle lock_cmd does not point at hypr/scripts/lock.sh" "set lock_cmd = ~/.config/hypr/scripts/lock.sh in hypridle.conf"
    fi
else
    add warn hypridle-conf "$HYPRIDLE_CONF not found" "create it with lock_cmd = ~/.config/hypr/scripts/lock.sh"
fi

# ── 6. SDDM theme configuration ───────────────────────────────────────────────
# Collect every [Theme] Current in name order; last wins.
sddm_files=()
# SDDM's own order (man sddm.conf): /usr/lib/sddm/sddm.conf.d, then /etc/sddm.conf.d, then /etc/sddm.conf;
# later wins, and files inside a folder are read in name order.
for dir in "$SDDM_DEFAULT_ROOT" "$SDDM_CONF_ROOT"; do
    [ -d "$dir" ] || continue
    while IFS= read -r -d '' f; do
        sddm_files+=("$f")
    done < <(find "$dir" -maxdepth 1 -name '*.conf' -print0 2>/dev/null | LC_ALL=C sort -z)
done
if [ -f "$SDDM_CONF_FILE" ]; then
    sddm_files+=("$SDDM_CONF_FILE")
fi

declare -A sddm_theme_from_file
conflict_count=0
effective_theme=""
effective_file=""
for f in "${sddm_files[@]}"; do
    theme="$(awk -F= '/^\[Theme\]/{in_theme=1} in_theme && /^Current/{gsub(/^[[:space:]]*Current[[:space:]]*=/,"",$2); gsub(/[[:space:]]*$/,"",$2); print $2; exit}' "$f" 2>/dev/null)"
    if [ -n "$theme" ]; then
        conflict_count=$((conflict_count + 1))
        effective_theme="$theme"
        effective_file="$f"
        sddm_theme_from_file["$f"]="$theme"
    fi
done

if [ "$conflict_count" -gt 1 ]; then
    names=""
    for f in "${sddm_files[@]}"; do
        [ -n "${sddm_theme_from_file[$f]:-}" ] && names="$names $f(${sddm_theme_from_file[$f]})"
    done
    add warn sddm-theme-conflict "multiple SDDM files set [Theme] Current:$names — last in name order wins ($effective_file -> $effective_theme)" "remove or edit the conflicting files so only one sets Current"
elif [ "$conflict_count" -eq 1 ]; then
    add ok sddm-theme "SDDM theme is $effective_theme (from $effective_file)" ""
else
    add warn sddm-theme "no [Theme] Current found in any SDDM config" "set Current in an /etc/sddm.conf.d/*.conf file"
fi

if [ -n "$effective_theme" ]; then
    if [ ! -d "$SDDM_THEME_DIR/$effective_theme" ]; then
        add fail sddm-theme-dir "SDDM theme '$effective_theme' is not installed under $SDDM_THEME_DIR" "install the theme, e.g. via qylock's sddm.sh, or point Current at an existing theme"
    else
        add ok sddm-theme-dir "SDDM theme directory $SDDM_THEME_DIR/$effective_theme exists" ""
    fi
fi

# ── output ────────────────────────────────────────────────────────────────────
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
