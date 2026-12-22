#!/usr/bin/env bash
# Rebuilds the edge light shader (chromeedge.frag -> chromeedge.frag.qsb) with Qt's qsb.
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
qsb="$(command -v qsb || echo /usr/lib/qt6/bin/qsb)"
"$qsb" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$here/chromeedge.frag.qsb" "$here/chromeedge.frag"
