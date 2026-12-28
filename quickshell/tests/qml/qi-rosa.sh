#!/usr/bin/env bash
# Rosa's island (Flags.islandKind "rosa", docs/QUICKINTOSH-IMPORT.md). Real Quickshell, fakes of
# the shell's services, throwaway home and state. Rosa's windows are layer-shell panels, which
# cannot be created off-screen, so this compiles them without creating them, and checks:
#  - rosa's integration, island window, dashboard, panels and the YEMI host compile (the only
#    error allowed is "No PanelWindow backend loaded" and types that fail because of it);
#  - brightness reads and sets the shell's own service (bridge), Jarvis is always off;
#  - the island style's root compiles with the Notch / Rosa switch;
#  - island keys and IPC open rosa's dashboard on the right page and close it (RosaBridge),
#    and the notch ignores them in rosa mode.
#   bash quickshell/tests/qml/qi-rosa.sh        exit 0 = pass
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
cat > "$tmp/modules/island/QiRosaCheck.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.rosa.services as Rosa
import qs.qi.yemi as Qi
import "../../services" as Fake
import "services" as IslandSvc
Item {
    // Island keys in rosa mode: RosaBridge answers, the notch bridge does not.
    Qi.RosaBridge { id: bridge }
    Qi.NotchBridge { keys: false }
    property var reveals: []
    property int closes: 0
    property int notchChanges: 0
    Connections { target: NotchState; function onExpandedChanged() { notchChanges++ } }
    Connections { target: ShelfState; function onReveal(page) { reveals.push(page) } function onCloseRequested() { closes++ } }
    function keys() {
        IslandSvc.IslandState.toggleRequested("media");        // opens page 3
        ShelfState.yemiDashboardOpen = true;
        IslandSvc.IslandState.toggleRequested("media");        // same tab: closes
        IslandSvc.IslandState.openRequested("stats");          // page 2
        IslandSvc.IslandState.toggleRequested("clipboard");    // other tab: page 7
        IslandSvc.IslandState.closeRequested();                // closes
        return JSON.stringify(reveals) === "[3,2,7]" && closes === 2 && notchChanges === 0;
    }
    // Every rosa and shelf file on its own: one that fails because of the missing layer-shell
    // backend would otherwise hide errors in the files it uses.
    readonly property var files: FILES_JSON
    property var pending: []
    function compile() {
        for (var i = 0; i < files.length; i++) {
            var c = Qt.createComponent(Qt.resolvedUrl("../../" + files[i]), Component.Asynchronous);
            pending.push({ name: files[i], c: c });
        }
    }
    Component.onCompleted: { compile(); BrightnessController.set(0.3); }
    Timer {
        // looks twice a second and ends as soon as nothing is still loading (at most 20 s)
        property int looks: 0
        interval: 500; repeat: true; running: true
        onTriggered: {
            if (++looks < 6 || (looks < 40 && pending.some(p => p.c.status === Component.Loading))) return;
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
            var bright = Math.abs(Fake.Brightness.lastSet - 0.3) < 0.001 && Math.abs(BrightnessController.value - 0.3) < 0.001;
            var jarvis = Rosa.Jarvis.active === false && Rosa.Jarvis.state === "idle";
            var keyed = keys();
            console.log("RESULT QIROSA " + (bad.length === 0 && bright && jarvis && keyed ? "ok"
                : "bad compile=[" + bad.join("\n  ") + "] brightness=" + bright + " jarvis=" + jarvis + " keys=" + keyed + " reveals=" + JSON.stringify(reveals) + " closes=" + closes + " notch=" + notchChanges));
            Qt.quit();
        }
    }
}
QML
files="$(cd "$tmp" && { printf '%s\n' qi/RosaIntegration.qml qi/yemi/RosaHost.qml modules/island/IslandRoot.qml; \
    find qi/rosa qi/island-shelf -name '*.qml' | sort; } | python3 -c 'import json,sys; print(json.dumps([l.strip() for l in sys.stdin if l.strip()]))')"
python3 - "$tmp/modules/island/QiRosaCheck.qml" "$files" <<'PY'
import sys
p, files = sys.argv[1], sys.argv[2]
s = open(p).read().replace("FILES_JSON", files)
open(p, "w").write(s)
PY
{ echo 'import QtQuick'; echo 'import Quickshell'; grep -E '^import qs\.qi\.' "$qs_root/shell.qml"; cat <<'QML'
ShellRoot {
    Loader { source: "modules/island/QiRosaCheck.qml"; onStatusChanged: if (status === Loader.Error) console.log("RESULT QIROSA loader error") }
}
QML
} > "$tmp/shell.qml"
log="$(cd "$tmp" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" QML_IMPORT_PATH="$plugin" \
    QT_QPA_PLATFORM=offscreen timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|not installed' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QIROSA ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT QIROSA|ERROR' | awk '!s[$0]++' | head -20
    printf '%s\n' "$bad" | awk '!s[$0]++' | head -10
    echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | awk '!s[$0]++' | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
