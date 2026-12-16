#!/usr/bin/env bash
# YEMI-Shell installer. Reads deps/manifest.toml (through deps/manifest.py) and does, in order:
#   preflight -> prerequisites -> packages -> config folders -> RICE_HOME -> services -> steps -> directories
# Safe to run again. `./install.sh --dry-run` shows everything it would do and changes nothing.
# Everything it prints is also written to ~/.cache/yemi-shell/install.log (not in a dry run).
set -uo pipefail

# ── arguments ─────────────────────────────────────────────────────────────────
DRY_RUN=false; YES=false; SKIP_SERVICES=false; SKIP_PACKAGES=false; SKIP_CONFIG=false; SKIP_STEPS=false
WITH_OPTIONAL=false; MINIMAL=false; PRINT_DEPS=false
COMPOSITOR="auto"; ONLY_MODULES=""; SKIP_MODULES=""

usage() {
    cat <<'EOF'
Usage: ./install.sh [options]

  --dry-run              show what would happen, change nothing (needs no sudo)
  -y, --yes              do not ask questions; AUR packages are built without a review prompt
  --compositor NAME      hyprland | niri | both | auto (default: what is installed, else both)
  --with-optional        also install the optional packages (zsh plugins, btop, ...)
  --minimal              only the core packages
  --no-packages          skip package installation
  --no-config            skip copying config folders into ~/.config
  --only A,B             deploy only these config folders      (see deps/manifest.toml [[module]])
  --skip A,B             deploy everything except these
  --no-services          do not enable system or user services
  --no-steps             skip the final scripts (lock screen, shell wiring, fish plugins)
  --print-deps           list every package with its reason and exit (for other distros)
  -h, --help             this text

Needs an Arch-based system (pacman). Run it as your normal user; sudo is used where needed.
EOF
}

while (($#)); do
    case "$1" in
        --dry-run) DRY_RUN=true ;;
        -y|--yes) YES=true ;;
        --compositor) shift; COMPOSITOR="${1:-}" ;;
        --compositor=*) COMPOSITOR="${1#*=}" ;;
        --with-optional) WITH_OPTIONAL=true ;;
        --minimal) MINIMAL=true ;;
        --no-packages) SKIP_PACKAGES=true ;;
        --no-config) SKIP_CONFIG=true ;;
        --only) shift; ONLY_MODULES="${1:-}" ;;
        --only=*) ONLY_MODULES="${1#*=}" ;;
        --skip) shift; SKIP_MODULES="${1:-}" ;;
        --skip=*) SKIP_MODULES="${1#*=}" ;;
        --no-services) SKIP_SERVICES=true ;;
        --no-steps) SKIP_STEPS=true ;;
        --print-deps) PRINT_DEPS=true ;;
        -h|--help) usage; exit 0 ;;
        *) echo "install.sh: unknown option: $1 (try --help)" >&2; exit 2 ;;
    esac
    shift
done
case "$COMPOSITOR" in auto|hyprland|niri|both) ;; *) echo "install.sh: --compositor must be hyprland, niri, both or auto" >&2; exit 2 ;; esac

# ── look ──────────────────────────────────────────────────────────────────────
if [[ -t 1 ]]; then
    RESET=$'\033[0m'; BOLD=$'\033[1m'; DIM=$'\033[2m'; RED=$'\033[31m'; GREEN=$'\033[32m'
    YELLOW=$'\033[33m'; CYAN=$'\033[36m'; MAGENTA=$'\033[35m'
else
    RESET=; BOLD=; DIM=; RED=; GREEN=; YELLOW=; CYAN=; MAGENTA=
fi
ok()   { printf "    %s[ OK ]%s %s\n" "$GREEN" "$RESET" "$*"; }
warn() { printf "    %s[WARN]%s %s\n" "$YELLOW" "$RESET" "$*"; WARNINGS=$((WARNINGS + 1)); }
err()  { printf "    %s[ERR ]%s %s\n" "$RED" "$RESET" "$*" >&2; FAILURES=$((FAILURES + 1)); }
info() { printf "    %s%s%s\n" "$DIM" "$*" "$RESET"; }
step() { STEP_N=$((STEP_N + 1)); printf "\n  %s%s[%d] %s%s\n" "$BOLD" "$CYAN" "$STEP_N" "$*" "$RESET"; }
WARNINGS=0; FAILURES=0; STEP_N=0

die() { printf "%sinstall.sh: %s%s\n" "$RED" "$*" "$RESET" >&2; exit 1; }

run() {
    if "$DRY_RUN"; then printf "    %sdry-run:%s %s\n" "$YELLOW" "$RESET" "$*"; return 0; fi
    "$@"
}

# confirm "question": yes when --yes or --dry-run; no (with a hint) when there is no terminal to ask on
confirm() {
    if "$YES" || "$DRY_RUN"; then return 0; fi
    if [[ ! -t 0 ]]; then warn "$1 (no terminal to ask on; run again with --yes to allow)"; return 1; fi
    local a; read -r -p "    $1 [y/N] " a
    [[ "$a" == [yY]* ]]
}

# ── where am I ────────────────────────────────────────────────────────────────
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST="$SCRIPT_DIR/deps/manifest.toml"
MANIFEST_PY="$SCRIPT_DIR/deps/manifest.py"
RICE="$HOME/.config"
[[ -f "$MANIFEST" && -f "$MANIFEST_PY" ]] || die "deps/manifest.toml not found next to install.sh; run it from a full clone of the repository"
[[ -f "$SCRIPT_DIR/quickshell/shell.qml" ]] || die "quickshell/shell.qml not found next to install.sh; run it from a full clone of the repository"
IN_PLACE=false
[[ "$(cd "$RICE" 2>/dev/null && pwd -P)" == "$(cd "$SCRIPT_DIR" && pwd -P)" ]] && IN_PLACE=true

mf() { python3 "$MANIFEST_PY" --manifest "$MANIFEST" "$@"; }

# --print-deps works on any distro and needs nothing but python
if "$PRINT_DEPS"; then
    command -v python3 >/dev/null 2>&1 || die "python3 is needed to read the manifest"
    mf packages | while IFS='|' read -r name alt tier group why check; do
        printf '%-12s %-10s %-38s %s\n' "$tier" "${group:--}" "$name${alt:+ (or $alt)}" "$why"
    done
    exit 0
fi

# ── log ───────────────────────────────────────────────────────────────────────
LOG="$HOME/.cache/yemi-shell/install.log"
if ! "$DRY_RUN"; then
    mkdir -p "$(dirname "$LOG")" && exec > >(tee -a "$LOG") 2>&1
    printf '\n=== install.sh %s  %s ===\n' "$*" "$(date '+%F %T')"
fi

banner() {
    printf "\n%s%s  YEMI-Shell installer%s\n" "$BOLD" "$MAGENTA" "$RESET"
    printf "%s  %s%s\n" "$DIM" "$("$DRY_RUN" && echo 'dry run: nothing will be changed' || echo "log: $LOG")" "$RESET"
}

# ── preflight ─────────────────────────────────────────────────────────────────
preflight() {
    step "Checking the system"
    [[ $EUID -ne 0 ]] || die "do not run this as root; run it as your normal user (sudo is used where needed)"
    if ! command -v pacman >/dev/null 2>&1; then
        err "This installer supports Arch-based systems (it needs pacman), and this is not one."
        info "You can still use the shell: './install.sh --print-deps' lists everything it needs, with the reason."
        exit 1
    fi
    ok "Arch-based system (pacman found)"
    if ! "$DRY_RUN"; then
        command -v sudo >/dev/null 2>&1 || die "sudo is required"
        sudo -v || die "sudo did not accept the password"
    fi
    [[ -d "$HOME" ]] || die "HOME is not set"
}

# Python, git and a build toolchain are needed before the manifest can even be read.
prerequisites() {
    step "Prerequisites (python, git, base-devel)"
    local need=() p
    for p in python git rsync base-devel; do
        pacman -T "$p" >/dev/null 2>&1 || need+=("$p")
    done
    if ((${#need[@]})); then
        info "installing: ${need[*]}"
        run sudo pacman -S --needed --noconfirm "${need[@]}" || { err "could not install ${need[*]}"; return 1; }
    else
        ok "already installed"
    fi
    command -v python3 >/dev/null 2>&1 || { "$DRY_RUN" && warn "python3 missing; a real run installs it first" ; }
    mf validate || die "deps/manifest.toml is not valid (see above)"
}

# ── compositor choice ─────────────────────────────────────────────────────────
GROUPS_WANTED=""
choose_compositor() {
    local c="$COMPOSITOR"
    if [[ "$c" == auto ]]; then
        local h=false n=false
        command -v Hyprland >/dev/null 2>&1 && h=true
        command -v niri >/dev/null 2>&1 && n=true
        if $h && ! $n; then c=hyprland; elif $n && ! $h; then c=niri; else c=both; fi
    fi
    case "$c" in hyprland) GROUPS_WANTED="hyprland" ;; niri) GROUPS_WANTED="niri" ;; both) GROUPS_WANTED="hyprland,niri" ;; esac
    info "compositor(s): ${GROUPS_WANTED//,/ and }"
}

# ── packages ──────────────────────────────────────────────────────────────────
AUR=""
find_aur_helper() {
    local h
    for h in paru yay; do command -v "$h" >/dev/null 2>&1 && { AUR="$h"; return 0; }; done
    return 1
}

ensure_aur_helper() {
    find_aur_helper && { ok "AUR helper: $AUR"; return 0; }
    warn "no AUR helper (paru or yay) found"
    confirm "Build yay from the AUR now?" || return 1
    if "$DRY_RUN"; then info "would build yay from https://aur.archlinux.org/yay.git"; AUR=yay; return 0; fi
    local tmp; tmp="$(mktemp -d)"
    git clone --depth 1 https://aur.archlinux.org/yay.git "$tmp/yay" && (cd "$tmp/yay" && makepkg -si --noconfirm)
    local rc=$?; rm -rf "$tmp"
    find_aur_helper || { err "could not install yay"; return 1; }
    return $rc
}

# missing_packages: prints "name" for every manifest package (honouring tier and compositor) that is not
# installed, neither directly nor through one of its `alt` names.
missing_packages() {
    local tiers="core,recommended"
    "$WITH_OPTIONAL" && tiers="core,recommended,optional"
    "$MINIMAL" && tiers="core"
    local name alt tier group why check
    mf packages --tier "$tiers" --group "$GROUPS_WANTED" | while IFS='|' read -r name alt tier group why check; do
        local args=("$name") a
        IFS=',' read -ra altarr <<<"$alt"
        for a in "${altarr[@]}"; do [[ -n "$a" ]] && args+=("$a"); done
        # pacman -T prints the arguments that are NOT satisfied; all of them unsatisfied = none installed
        local unsat; unsat="$(pacman -T "${args[@]}" 2>/dev/null | wc -l)"
        ((unsat == ${#args[@]})) && printf '%s|%s\n' "$name" "$why"
    done
}

install_packages() {
    step "Packages"
    if "$SKIP_PACKAGES"; then info "skipped (--no-packages)"; return 0; fi
    local lines=() line
    mapfile -t lines < <(missing_packages)
    if ((${#lines[@]} == 0)); then ok "everything is installed"; return 0; fi

    local repo=() aur=() name why
    for line in "${lines[@]}"; do
        name="${line%%|*}"; why="${line#*|}"
        if pacman -Si "$name" >/dev/null 2>&1; then repo+=("$name"); else aur+=("$name"); fi
        printf '    %s- %s%s %s(%s)%s\n' "$DIM" "$RESET" "$name" "$DIM" "$why" "$RESET"
    done
    info "${#repo[@]} from the repositories, ${#aur[@]} from the AUR (built from source on this machine)"
    confirm "Install these ${#lines[@]} packages?" || { warn "packages skipped"; return 0; }

    if ((${#repo[@]})); then
        run sudo pacman -S --needed --noconfirm "${repo[@]}" || err "pacman could not install: ${repo[*]}"
    fi
    if ((${#aur[@]})); then
        if ensure_aur_helper; then
            local flags=(-S --needed); "$YES" && flags+=(--noconfirm)
            run "$AUR" "${flags[@]}" "${aur[@]}" || err "$AUR could not install: ${aur[*]}"
        else
            err "AUR packages not installed: ${aur[*]}"
        fi
    fi
}

# ── config folders ────────────────────────────────────────────────────────────
BACKUP_DIR="$HOME/.config/yemi-shell-backup/$(date +%Y%m%d-%H%M%S)"
selected() {   # selected NAME: honours --only / --skip
    local n="$1"
    [[ -z "$ONLY_MODULES" || ",$ONLY_MODULES," == *",$n,"* ]] && [[ ",$SKIP_MODULES," != *",$n,"* ]]
}

# rsync arguments shared by the check and the copy. `keep` paths are not overwritten when they already exist.
rsync_args() {   # rsync_args DEST EXCLUDES KEEP
    local dest="$1" excl="$2" keep="$3" e k
    RSYNC_ARGS=(-rlpc --exclude .git --exclude __pycache__)
    for e in ${excl//,/ }; do RSYNC_ARGS+=(--exclude "/$e"); done
    for k in ${keep//,/ }; do [[ -e "$dest/$k" ]] && RSYNC_ARGS+=(--exclude "/$k"); done
}

# module_changes SRC DEST EXCLUDES KEEP: succeeds when copying would create or change at least one file
module_changes() {
    local src="$1" dest="$2"
    [[ -d "$dest" ]] || return 0
    rsync_args "$dest" "$3" "$4"
    rsync "${RSYNC_ARGS[@]}" -n -i "$src"/ "$dest"/ 2>/dev/null | grep -qE '^[^.]|^\.f'
}

# Merges into an existing folder (nothing of yours is deleted, `keep` files stay as they are); every file that
# gets replaced is first saved under the backup folder.
deploy_module() {   # name src dest excludes keep
    local name="$1" src="$SCRIPT_DIR/$2" dest="$HOME/$3" excl="$4" keep="$5"
    [[ -d "$src" ]] || { warn "$name: $2 is missing from the repository"; return 0; }
    if [[ -L "$dest" ]]; then
        warn "$name: $dest is a symlink (probably your own dotfiles setup); leaving it alone"
        return 0
    fi
    if [[ -d "$dest" ]] && ! module_changes "$src" "$dest" "$excl" "$keep"; then
        ok "$name: already up to date"
        return 0
    fi
    local existed=false; [[ -d "$dest" ]] && existed=true
    rsync_args "$dest" "$excl" "$keep"
    local args=("${RSYNC_ARGS[@]}")
    "$existed" && args+=(--backup --backup-dir="$BACKUP_DIR/$name")
    run mkdir -p "$dest"
    run rsync "${args[@]}" "$src"/ "$dest"/ || { err "$name: copy failed"; return 0; }
    if "$existed"; then ok "$name: updated in ${dest/#$HOME/~} (replaced files saved in ${BACKUP_DIR/#$HOME/~}/$name)"
    else ok "$name: installed to ${dest/#$HOME/~}"; fi
}

# Files that were written with the author's home folder in them get yours.
render_user_paths() {
    local f="$HOME/.config/hypr/hypridle.conf"
    [[ -f "$f" ]] || return 0
    if grep -q '/home/yemi/' "$f"; then
        run sed -i "s|/home/yemi/|$HOME/|g" "$f"
        info "hypridle.conf: paths point at $HOME now"
    fi
}

deploy_config() {
    step "Config folders -> ~/.config"
    if "$SKIP_CONFIG"; then info "skipped (--no-config)"; return 0; fi
    if "$IN_PLACE"; then ok "running from ~/.config, nothing to copy"; return 0; fi

    local mods=() name src dest group excl keep why
    while IFS='|' read -r name src dest group excl keep why; do
        selected "$name" && mods+=("$name|$src|$dest|$excl|$keep")
    done < <(mf modules --group "$GROUPS_WANTED")

    local replace=() m
    for m in "${mods[@]}"; do
        IFS='|' read -r name src dest excl keep <<<"$m"
        [[ -d "$HOME/$dest" && ! -L "$HOME/$dest" ]] && module_changes "$SCRIPT_DIR/$src" "$HOME/$dest" "$excl" "$keep" && replace+=("$name")
    done
    if ((${#replace[@]})); then
        warn "These existing config folders will be updated; files that get replaced are saved in $BACKUP_DIR: ${replace[*]}"
        confirm "Go ahead?" || { warn "config folders skipped"; return 0; }
    fi
    for m in "${mods[@]}"; do
        IFS='|' read -r name src dest excl keep <<<"$m"
        deploy_module "$name" "$src" "$dest" "$excl" "$keep"
    done
    render_user_paths
}

# ── RICE_HOME ─────────────────────────────────────────────────────────────────
ensure_rice_home() {
    step "RICE_HOME"
    local env_d="$HOME/.config/environment.d/rice.conf" hypr_env="$HOME/.config/hypr/modules/env.lua"
    if grep -q '^RICE_HOME=' "$env_d" 2>/dev/null; then
        ok "environment.d/rice.conf already sets it"
    else
        run mkdir -p "$(dirname "$env_d")"
        if "$DRY_RUN"; then info "would add RICE_HOME=$RICE to $env_d"; else printf 'RICE_HOME=%s\n' "$RICE" >> "$env_d"; ok "added RICE_HOME to environment.d/rice.conf"; fi
    fi
    # env.lua is Lua. Older installers appended a hyprlang line ("env = RICE_HOME,...") to it, which is a Lua
    # syntax error and stops Hyprland from loading any config. RICE_HOME comes from environment.d instead.
    if [[ -f "$hypr_env" ]] && grep -q '^env = RICE_HOME,' "$hypr_env"; then
        run sed -i '/^env = RICE_HOME,/d' "$hypr_env"
        ok "removed a stray hyprlang line from hypr/modules/env.lua (it broke Hyprland's Lua config)"
    fi
}

# ── services ──────────────────────────────────────────────────────────────────
enable_services() {
    step "Services"
    if "$SKIP_SERVICES"; then info "skipped (--no-services)"; return 0; fi
    local unit scope mode group file why unitdir="$HOME/.config/systemd/user" reload=false
    local rows=()
    mapfile -t rows < <(mf services --group "$GROUPS_WANTED")
    for row in "${rows[@]}"; do
        IFS='|' read -r unit scope mode group file why <<<"$row"
        # (when the clone is ~/.config the unit may already be where it should be: install would refuse to copy a file onto itself)
        if [[ -n "$file" && -f "$SCRIPT_DIR/$file" ]] && ! [[ "$SCRIPT_DIR/$file" -ef "$unitdir/$unit" ]]; then
            run mkdir -p "$unitdir"; run install -m 644 "$SCRIPT_DIR/$file" "$unitdir/$unit"; reload=true
        fi
    done
    "$reload" && run systemctl --user daemon-reload
    for row in "${rows[@]}"; do
        IFS='|' read -r unit scope mode group file why <<<"$row"
        local flags=(enable); [[ "$mode" == now ]] && flags+=(--now)
        if [[ "$scope" == system ]]; then
            run sudo systemctl "${flags[@]}" "$unit" && ok "$unit" || warn "could not enable $unit ($why)"
        else
            run systemctl --user "${flags[@]}" "$unit" && ok "$unit ($scope)" || warn "could not enable $unit for your user ($why)"
        fi
    done
}

# ── third-party git projects (pinned) ─────────────────────────────────────────
install_git_deps() {
    local rows=() row name url ref dest build link check why
    mapfile -t rows < <(mf git --group "$GROUPS_WANTED")
    ((${#rows[@]} == 0)) && return 0
    step "Third-party projects (pinned)"
    for row in "${rows[@]}"; do
        IFS='|' read -r name url ref dest build link check why <<<"$row"
        dest="${dest:-$HOME/.local/share/yemi-shell/vendor/$name}"; dest="${dest/#\~/$HOME}"
        if [[ -d "$dest/.git" ]] && [[ "$(git -C "$dest" rev-parse HEAD 2>/dev/null)" == "$(git -C "$dest" rev-parse "$ref^{commit}" 2>/dev/null)" ]]; then
            ok "$name: already at $ref"
        else
            run mkdir -p "$(dirname "$dest")"
            if [[ ! -d "$dest/.git" ]]; then
                run git clone --quiet "$url" "$dest" || { err "$name: could not clone $url"; continue; }
            else
                run git -C "$dest" fetch --quiet --tags origin || { err "$name: could not fetch"; continue; }
            fi
            run git -C "$dest" checkout --quiet "$ref" || { err "$name: could not check out $ref"; continue; }
            [[ -n "$build" ]] && { run bash -c "cd '$dest' && $build" || { err "$name: build failed"; continue; }; }
            ok "$name: $ref"
        fi
        local l links=()
        IFS=',' read -ra links <<<"$link"
        for l in "${links[@]}"; do
            [[ -n "$l" ]] || continue
            local from="${l%% -> *}" to="${l##* -> }"; to="${to/#\~/$HOME}"
            run mkdir -p "$(dirname "$to")"; run ln -sfn "$dest/$from" "$to"
        done
        [[ -n "$check" ]] && { "$DRY_RUN" || bash -c "$check" >/dev/null 2>&1 || warn "$name: check failed ($check)"; }
    done
}

# ── steps (repo scripts) ──────────────────────────────────────────────────────
run_steps() {
    step "Finishing touches"
    if "$SKIP_STEPS"; then info "skipped (--no-steps)"; return 0; fi
    local name cmd network requires question why row rows=()
    mapfile -t rows < <(mf steps --group "$GROUPS_WANTED")   # not `while read < <()`: confirm must keep the terminal
    for row in "${rows[@]}"; do
        IFS='|' read -r name cmd network requires question why <<<"$row"
        local script="$RICE/$cmd"
        "$IN_PLACE" || [[ -f "$script" ]] || script="$SCRIPT_DIR/$cmd"
        if [[ -n "$requires" ]] && ! command -v "$requires" >/dev/null 2>&1 && ! "$DRY_RUN"; then
            info "$name: skipped ($requires is not installed)"; continue
        fi
        [[ -f "$script" ]] || { warn "$name: $cmd not found"; continue; }
        if [[ -n "$question" ]] && ! confirm "$question"; then info "$name: skipped"; continue; fi
        # In a dry run the scripts are asked what they would do (they all support --dry-run and change nothing).
        local flag=(); "$DRY_RUN" && flag=(--dry-run)
        if bash "$script" "${flag[@]}"; then ok "$name: $why"; else warn "$name did not finish; run it again later: bash $script"; fi
    done
}

# ── folders the shell expects ─────────────────────────────────────────────────
prepare_dirs() {
    step "Folders"
    run mkdir -p "$HOME/Pictures/Wallpapers" "$HOME/Pictures/Screenshots" "$HOME/.config/quickshell/state" "$HOME/.local/state/quickshell"
    ok "~/Pictures/Wallpapers, ~/Pictures/Screenshots and the shell's state folders exist"
}

# ── summary ───────────────────────────────────────────────────────────────────
finish() {
    step "Done"
    if "$DRY_RUN"; then
        ok "dry run finished; nothing was changed. Run ./install.sh to do it."
        return 0
    fi
    if ((FAILURES > 0)); then err "$FAILURES step(s) failed; the lines above say which. Fix them and run ./install.sh again (it only does what is left)."
    else ok "YEMI-Shell is installed$( ((WARNINGS > 0)) && echo " ($WARNINGS warning(s))")"; fi
    cat <<EOF

  Next steps:
    1. Put wallpapers in ~/Pictures/Wallpapers
    2. Start the shell now:      ~/.config/quickshell/scripts/start-shell.sh
    3. Start it at login (the installer does not edit your compositor config):
         Hyprland:  exec-once = ~/.config/quickshell/scripts/start-shell.sh
         Niri:      spawn-at-startup "bash" "-lc" "~/.config/quickshell/scripts/start-shell.sh"
    4. Open a new terminal to see the picture greeting (fish users: run shell-env/setup-fish.sh once)
    5. Lock screen check:        bash ~/.config/quickshell/scripts/lock-health.sh
  Files the installer replaced were saved in ~/.config/yemi-shell-backup/ (delete it when you are happy).
EOF
    ((FAILURES == 0))
}

# ── main ──────────────────────────────────────────────────────────────────────
banner
preflight
prerequisites || exit 1
choose_compositor
install_packages
deploy_config
ensure_rice_home
enable_services
install_git_deps
run_steps
prepare_dirs
finish
