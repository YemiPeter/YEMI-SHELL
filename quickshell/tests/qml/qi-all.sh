#!/usr/bin/env bash
# Every QML file of the YEMI SHELL layer (qi/: the Mac desktop style and the parts the other
# styles use) compiles on its own, plus the island style's root. Real Quickshell, fakes of the
# shell's services, throwaway home and state. Off-screen there is no layer-shell backend, so
# "No PanelWindow backend loaded" (and types failing only because of it) is the one error allowed.
#   bash quickshell/tests/qml/qi-all.sh        exit 0 = pass
set -u
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"   # read before HOME is a throwaway
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules/pill" "$tmp/state" "$tmp/home"
cp -r "$qs_root/qi" "$tmp/qi"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cp -r "$here/fakes/services" "$tmp/services"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/pill-singletons" "$tmp/modules/pill/Singletons"
# real parts the island uses: pure logic, the compositor layer and the pill's Wi-Fi glyph
cp "$qs_root"/services/*.js "$tmp/services/"
cp -r "$qs_root/compositor" "$tmp/compositor"
cp -r "$qs_root/look" "$tmp/look"
cp "$qs_root/modules/pill/WifiGlyph.qml" "$tmp/modules/pill/"
# Loaded later through a Loader from modules/island, like the live shell (see qi-island.sh).
cat > "$tmp/modules/island/QiAllCheck.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.yemi as Qi
import "../../services" as Fake
import "services" as IslandSvc
Item {
    // Every file on its own: one that fails because of the missing layer-shell backend would
    // otherwise hide errors in the files it uses.
    readonly property var files: FILES_JSON
    property var pending: []
    function compile() {
        for (var i = 0; i < files.length; i++) {
            var c = Qt.createComponent(Qt.resolvedUrl("../../" + files[i]), Component.Asynchronous);
            pending.push({ name: files[i], c: c });
        }
    }
    Component.onCompleted: { compile(); }
    Timer {
        // looks twice a second and ends as soon as nothing is still loading (at most 90 s)
        property int looks: 0
        interval: 500; repeat: true; running: true
        onTriggered: {
            if (++looks < 6 || (looks < 180 && pending.some(p => p.c.status === Component.Loading))) return;
            var bad = [];
            for (var i = 0; i < pending.length; i++) {
                var p = pending[i];
                if (p.c.status === Component.Ready) continue;
                if (p.c.status !== Component.Error) { bad.push(p.name + " status " + p.c.status); continue; }
                // Off-screen there is no layer-shell backend, so files with a PanelWindow (and
                // everything using them) cannot compile; any other root error is a real one.
                var roots = p.c.errorString().split("\n").filter(function (l) {
                    return l.trim() !== "" && !/Type \S+ unavailable/.test(l) && !/No PanelWindow backend loaded/.test(l);
                });
                if (roots.length) bad.push(p.name + ": " + roots.join(" ; "));
            }
            console.log("RESULT QIALL " + (bad.length === 0 ? "ok"
                : "bad compile=[" + bad.join("\n  ") + "]"));
            Qt.quit();
        }
    }
}
QML
files="$(cd "$tmp" && { printf '%s\n' modules/island/IslandRoot.qml; \
    find qi -name '*.qml' -not -path 'qi/tools/*' | sort; } | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))')"
python3 - "$tmp/modules/island/QiAllCheck.qml" "$files" <<'PY'
import sys
p, files = sys.argv[1], sys.argv[2]
s = open(p).read().replace("FILES_JSON", files)
open(p, "w").write(s)
PY
{ echo 'import QtQuick'; echo 'import Quickshell'; grep -E '^import qs\.qi\.' "$qs_root/shell.qml"; cat <<'QML'
ShellRoot {
    Loader { source: "modules/island/QiAllCheck.qml"; onStatusChanged: if (status === Loader.Error) console.log("RESULT QIALL loader error") }
}
QML
} > "$tmp/shell.qml"
log="$(cd "$tmp" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QML_IMPORT_PATH="$plugin" \
    QT_QPA_PLATFORM=offscreen timeout 150 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|not installed' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QIALL ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT QIALL|ERROR' | awk '!s[$0]++' | head -20
    printf '%s\n' "$bad" | awk '!s[$0]++' | head -10
    echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | awk '!s[$0]++' | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
