#!/usr/bin/env bash
# Builds rosa's islandd (Rust, GPL-3.0) the way Quickintosh's Nix build does (modules/rice.nix,
# rosaIslandd: their two patches, default features, so no Jarvis voice assistant) and installs it
# to ~/.local/share/yemi-shell/bin/islandd, where qi/rosa/services read it. Needs cargo; the first
# build downloads its crates from crates.io into ~/.cargo.
#   bash quickshell/qi/tools/build-islandd.sh <rosa checkout @ 1944500> <quickintosh checkout>
set -euo pipefail
rosa="${1:?rosa checkout}"; qi="${2:?quickintosh checkout}"
work="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-qi/islandd-build"
dest="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/bin"
rm -rf "$work"; mkdir -p "$work" "$dest"
cp -r "$rosa/src/islandd/." "$work/src-tree"
cd "$work/src-tree"
for p in islandd-downloads.patch islandd-nvidia.patch; do patch -p1 < "$qi/modules/quickintosh/$p"; done
CARGO_TARGET_DIR="$work/target" cargo build --release --locked
install -m 755 "$work/target/release/islandd" "$dest/islandd"
echo "installed $dest/islandd"
