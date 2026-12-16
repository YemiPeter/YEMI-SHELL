#!/usr/bin/env fish
# Print the current tide prompt settings as `set -U` lines. Regenerate the tracked file after you change the
# prompt with `tide configure`:   fish shell-env/dump-tide.fish > fish/tide-settings.fish
echo "# Tide prompt settings, as universal variables."
echo "# Applied once by shell-env/setup-fish.sh after tide is installed (--reset-prompt applies them again)."
echo "# Regenerate from a configured shell:  fish shell-env/dump-tide.fish > fish/tide-settings.fish"
for v in (set -nU | string match -r '^tide_.*' | sort)
    printf 'set -U %s' $v
    for x in $$v
        printf ' %s' (string escape -- $x)
    end
    printf '\n'
end
