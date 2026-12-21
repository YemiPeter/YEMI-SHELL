#!/usr/bin/env bash
# Runs the YEMI-Shell Quickshell instance in the foreground, for yemi-shell.service
# (systemd/user/yemi-shell.service), which restarts it if it crashes. start-shell.sh does the
# session checks (Wayland socket, wallpaper daemon) and then starts that service.
set -u
export RICE_HOME="${RICE_HOME:-$HOME/.config}"
# Native QML plugins built for the island style (qi/tools/build-native.sh), before any system copy.
YEMI_QML="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
[ -d "$YEMI_QML" ] && export QML_IMPORT_PATH="$YEMI_QML${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
# The same command line start-shell.sh and reload-shell.sh look for (pgrep -xf).
exec quickshell -p "$RICE_HOME/quickshell/shell.qml"
