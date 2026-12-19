#!/usr/bin/env bash
# Builds Quickintosh's native QML plugin (Quickintosh.Render: frame pacing,
# window geometry and video frames for the glass) into the user's data folder.
# No sudo; nothing system-wide. scripts/start-shell.sh adds the folder to
# QML_IMPORT_PATH.
#   bash qi/tools/build-native.sh <quickintosh checkout>
# Needs cmake, ninja and Qt 6 (base, declarative, multimedia) dev files.
set -euo pipefail
repo="${1:?usage: build-native.sh <quickintosh checkout>}"
src="$repo/modules/quickintosh/rendering/native"
build="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-qi/native-build"
prefix="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell"
[ -f "$src/CMakeLists.txt" ] || { echo "no native plugin source at $src" >&2; exit 1; }
rm -rf "$build"
cmake -S "$src" -B "$build" -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF -DCMAKE_INSTALL_PREFIX="$prefix"
cmake --build "$build"
cmake --install "$build"
echo "installed: $prefix/lib/qt-6/qml/Quickintosh/Render"
