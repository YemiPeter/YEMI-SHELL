#!/usr/bin/env bash
# Compat shim: the real reload lives in scripts/reload-shell.sh (it targets
# only this config's instance and relaunches through start-shell.sh).
exec bash "${RICE_HOME:-$HOME/.config}/quickshell/scripts/reload-shell.sh" "$@"
