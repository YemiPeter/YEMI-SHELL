#!/usr/bin/env bash
# Opens the Settings window (Quickintosh's Settings app, quickshell/qi-settings.qml), on a page if
# one is given: appearance, notifications, sound, focus, wifi, bluetooth, weather, about.
#   bash ~/.config/quickshell/scripts/open-settings.sh [page]
# The window runs as its own Quickshell instance: if it is already open it is shown and moved to
# the page, otherwise it is started. It quits five seconds after it is closed.
set -u
root="$(cd "$(dirname "$0")/.." && pwd)/qi-settings.qml"
page="${1:-}"
if quickshell -p "$root" ipc call settingsWindow open "$page" >/dev/null 2>&1; then exit 0; fi
export QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
QUICKINTOSH_PAGE="$page" setsid -f quickshell -p "$root" --no-duplicate >/dev/null 2>&1
