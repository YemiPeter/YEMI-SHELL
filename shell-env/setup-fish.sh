#!/usr/bin/env bash
# shell-env/setup-fish.sh: install the fish plugins from fish/fish_plugins and apply the tide prompt look.
#
#   shell-env/setup-fish.sh               install/refresh plugins; apply the prompt settings the first time
#   shell-env/setup-fish.sh --dry-run     show what would happen, change nothing
#   shell-env/setup-fish.sh --reset-prompt   apply fish/tide-settings.fish again (overwrites your tide settings)
#
# The repo no longer carries fisher, tide and nvm.fish as copied files. fish/fish_plugins names each plugin with a
# pinned version, and fisher downloads exactly those. Needs git and a network connection the first time.
# The plugin files end up in fish/functions, fish/conf.d and fish/completions, where git ignores them.
set -uo pipefail

DRY=0; RESET=0
for a in "$@"; do
    case "$a" in
        --dry-run) DRY=1 ;;
        --reset-prompt) RESET=1 ;;
        -h|--help) sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "shell-env/setup-fish.sh: unknown argument: $a" >&2; exit 2 ;;
    esac
done

REPO="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
FISH_DIR="${YEMI_FISH_DIR:-${XDG_CONFIG_HOME:-$HOME/.config}/fish}"
PLUGINS="$REPO/fish/fish_plugins"
SETTINGS="$REPO/fish/tide-settings.fish"
FISHER_REF="$(sed -n 's|^jorgebucaran/fisher@\(.*\)$|\1|p' "$PLUGINS" 2>/dev/null | head -n 1)"

say() { printf 'shell-env: %s\n' "$*"; }
die() { printf 'shell-env/setup-fish.sh: %s\n' "$*" >&2; exit 1; }
run() { if [ "$DRY" = 1 ]; then printf 'dry-run: %s\n' "$*"; else "$@"; fi; }

command -v fish >/dev/null 2>&1 || die "fish is not installed (sudo pacman -S fish)"
[ -f "$PLUGINS" ] || die "$PLUGINS not found"
[ -n "$FISHER_REF" ] || die "fish_plugins must list jorgebucaran/fisher@<version> first"

# fisher reads and writes $__fish_config_dir/fish_plugins, which is this repo's file when fish/ is ~/.config/fish.
if [ "$(cd "$FISH_DIR" 2>/dev/null && pwd -P)" != "$(cd "$REPO/fish" && pwd -P)" ]; then
    say "note: $FISH_DIR is not $REPO/fish; copying fish_plugins there so fisher can read it"
    run mkdir -p "$FISH_DIR"
    run cp "$PLUGINS" "$FISH_DIR/fish_plugins"
fi

have_fisher() { fish -c 'functions -q fisher' >/dev/null 2>&1; }

if have_fisher; then
    say "fisher is installed; updating plugins from fish_plugins"
    run fish -c 'fisher update'
else
    say "fisher is not installed; fetching fisher $FISHER_REF to bootstrap"
    if [ "$DRY" = 1 ]; then
        echo "dry-run: git clone --depth 1 --branch $FISHER_REF https://github.com/jorgebucaran/fisher <tmp> && fish -c 'source <tmp>/functions/fisher.fish; fisher update'"
    else
        tmp="$(mktemp -d)" || die "could not make a temp directory"
        trap 'rm -rf "$tmp"' EXIT
        git clone --quiet --depth 1 --branch "$FISHER_REF" https://github.com/jorgebucaran/fisher "$tmp/fisher" \
            || die "could not download fisher $FISHER_REF"
        fish -c "source '$tmp/fisher/functions/fisher.fish'; fisher update" || die "fisher could not install the plugins"
    fi
fi

# The prompt look: only the first time, so your own `tide configure` changes are not overwritten.
applied="$(fish -c 'set -q _yemi_tide_applied; and echo yes' 2>/dev/null || true)"
if [ "$RESET" = 1 ] || [ "$applied" != "yes" ]; then
    if [ -f "$SETTINGS" ]; then
        say "applying the tide prompt settings from fish/tide-settings.fish"
        run fish -c "source '$SETTINGS'; set -U _yemi_tide_applied 1"
    fi
else
    say "tide settings already applied (use --reset-prompt to apply them again)"
fi
say "done. Open a new fish shell."
