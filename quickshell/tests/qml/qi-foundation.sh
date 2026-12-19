#!/usr/bin/env bash
# Loads the Quickintosh foundation (qi/: motion, theme, settings, glass) in a
# real Quickshell against fakes, with a throwaway state folder, and checks:
#  - nothing fails to load;
#  - the theme never touches Hyprland or system settings (applyToCompositor off);
#  - the accent follows the wallpaper colours (Dyn) and the glass reads the
#    shell's wallpaper; the settings file lands in the shell's state folder.
#   bash quickshell/tests/qml/qi-foundation.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cp -r "$qs_root/qi" "$tmp/qi"
cp -r "$here/fakes/singletons" "$tmp/singletons"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.components.glass
import "singletons" as FakeS
ShellRoot {
    FloatingWindow {
        implicitWidth: 320; implicitHeight: 200; color: "black"
        LiquidGlassBackdrop { id: bd; anchors.fill: parent; wallpaperPath: ShellConfig.options.wallpaper.path; captureWindows: false; element: "dock" }
        TahoeGlass { anchors.fill: parent; backdrop: bd }
        BoxGlass { width: 100; height: 60 }
        SplitGlass { width: 100; height: 60 }
        GlassRim { width: 100; height: 60 }
    }
    Timer {
        interval: 1500; running: true
        onTriggered: {
            var noSystem = Theme.applyToCompositor === false;
            var accentOk = Qt.colorEqual(Theme.accent, FakeS.Dyn.primary);
            var wallOk = ShellConfig.options.wallpaper.path === FakeS.WallpaperState.current;
            var fileOk = ShellConfig.filePath.indexOf("/state/quickshell/island-config.json") > 0;
            var motionOk = ShellMotion.spatial() === 500 && ShellMotion.fade(0.5) === 150;
            console.log("RESULT QI " + (noSystem && accentOk && wallOk && fileOk && motionOk ? "ok"
                : "bad system=" + noSystem + " accent=" + accentOk + " wall=" + wallOk + " file=" + fileOk + " motion=" + motionOk));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|Cannot |is not defined|Type .* unavailable|failed to load|Unable to assign|Failed to|shader' | grep -v 'Cannot open' | grep -v 'VDPAU backend' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QI ok'; then
    printf "%s\n" "$log" | grep -E "RESULT QI|ERROR" | head -40
    printf '%s\n' "$bad" | head -10
    echo "DONE bad=1"; exit 1
fi
if [ ! -f "$tmp/state/quickshell/island-config.json" ]; then echo "settings file not written to the state folder"; echo "DONE bad=1"; exit 1; fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | head -20; echo "DONE bad=$(printf '%s\n' "$bad" | wc -l)"; exit 1; fi
echo "DONE bad=0"
