#!/usr/bin/env bash
# Resets the launcher's app-usage ranking (modules/pill/Launcher.qml keeps it in
# $XDG_STATE_HOME/yemi-shell/launcher-usage.json). Run by
# quickshell-reset-app-usage.service on logout, if that service is enabled.
set -euo pipefail

usage_file="${XDG_STATE_HOME:-$HOME/.local/state}/yemi-shell/launcher-usage.json"
tmp_file="${usage_file}.tmp"

mkdir -p "$(dirname "$usage_file")"
printf '{}\n' > "$tmp_file"
mv "$tmp_file" "$usage_file"
