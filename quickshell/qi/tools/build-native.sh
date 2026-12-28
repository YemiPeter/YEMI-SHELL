#!/usr/bin/env bash
# Builds YEMI SHELL's native QML plugin (YemiShell.Render: frame pacing,
# window geometry and video frames for the glass) into the user's data folder.
# No sudo; nothing system-wide. scripts/start-shell.sh adds the folder to
# QML_IMPORT_PATH.
#   bash qi/tools/build-native.sh <yemi-shell checkout>
# Needs cmake, ninja and Qt 6 (base, declarative, multimedia) dev files.
set -euo pipefail
repo="${1:?usage: build-native.sh <yemi-shell checkout>}"
src="$repo/modules/quickintosh/rendering/native"
here="$(cd "$(dirname "$0")" && pwd)"
build="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-qi/native-build"
prefix="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell"
[ -f "$src/CMakeLists.txt" ] || { echo "no native plugin source at $src" >&2; exit 1; }
rm -rf "$build" "$build-src"
mkdir -p "$(dirname "$build")"; cp -r "$src" "$build-src"
python3 "$here/rename.py" "$build-src" >/dev/null      # the plugin carries YEMI SHELL's name (YemiShell.Render)
cmake -S "$build-src" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DCMAKE_INSTALL_PREFIX="$prefix"
cmake --build "$build"
cmake --install "$build"
echo "installed: $prefix/lib/qt-6/qml/YemiShell/Render"
