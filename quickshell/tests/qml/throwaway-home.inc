# Sourced by every test here right after it made $tmp: from now on "home" is a folder in it, so a test can never read
# or write the user's own settings, notes or lists. Only the compiled plugin is still taken from the real one.
export QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
unset XDG_CONFIG_HOME XDG_STATE_HOME XDG_CACHE_HOME XDG_DATA_HOME
export HOME="$tmp/home"
mkdir -p "$HOME/.config" "$HOME/.local/state" "$HOME/.local/share" "$HOME/.cache"
# Nor its battery and power mode: half full and plugged in, whatever this laptop does (services/PowerAlerts.qml).
export YEMI_SHELL_PRETEND_BATTERY=64,1
