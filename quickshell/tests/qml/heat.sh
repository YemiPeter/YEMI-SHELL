#!/usr/bin/env bash
# services/Heat.qml with pretend sensors in a throwaway folder (readings sped up): hot only after three hot readings,
# lets go once cooled, the fan's speed, and the 20 s preview.   bash quickshell/tests/qml/heat.sh   exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/services" "$tmp/singletons" "$tmp/scripts" "$tmp/qi/yemi/notchrest" "$tmp/hw/hwmon0" "$tmp/tz"
sed 's/interval: 5000; repeat/interval: 200; repeat/' "$qs_root/services/Heat.qml" > "$tmp/services/Heat.qml"
echo "singleton Heat 1.0 Heat.qml" > "$tmp/services/qmldir"
cp "$qs_root/scripts/heat-sensors.sh" "$tmp/scripts/"
cp "$qs_root/qi/yemi/notchrest/notchrest.js" "$tmp/qi/yemi/notchrest/"
cp "$here/fakes/singletons/"* "$tmp/singletons/"
echo "Package id 0" > "$tmp/hw/hwmon0/temp1_label"; echo 60000 > "$tmp/hw/hwmon0/temp1_input"
echo 3000 > "$tmp/hw/hwmon0/fan1_input"; echo 5800 > "$tmp/hw/hwmon0/fan1_max"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import "services" as S
ShellRoot {
    id: root
    property var bad: []
    readonly property bool started: S.Heat.enabled     // the service starts when first used
    function want(ok, what) { if (!ok) bad.push(what); }
    function put(t) { w.command = ["sh", "-c", "echo " + t + " > " + Quickshell.shellPath("hw/hwmon0/temp1_input")]; w.running = true; }
    Process { id: w }
    Timer { interval: 1000; running: true; onTriggered: { want(S.Heat.temp === 60 && !S.Heat.hot, "60 is not hot: " + S.Heat.temp);
        want(S.Heat.rpm === 3000 && S.Heat.fanMax === 5800, "the fan: " + S.Heat.rpm + "/" + S.Heat.fanMax); put(88000) } }
    Timer { interval: 2500; running: true; onTriggered: { want(S.Heat.hot && S.Heat.temp === 88, "88 for a while is hot"); put(80000) } }
    Timer { interval: 3500; running: true; onTriggered: { want(S.Heat.hot, "80 is still hot"); put(70000) } }
    Timer { interval: 4500; running: true; onTriggered: { want(!S.Heat.hot, "70 has cooled"); S.Heat.preview(97); want(S.Heat.hot && S.Heat.temp === 97, "preview"); S.Heat.preview(0); want(!S.Heat.hot && S.Heat.temp === 70, "preview off");
        console.log("RESULT HEAT " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() } }
}
QML
log="$(cd "$tmp" && HWMON="$tmp/hw" THERMAL="$tmp/tz" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" 2>&1)"
if printf '%s\n' "$log" | grep -q "RESULT HEAT ok"; then echo "PASS heat"; else printf '%s\n' "$log" | tail -8; echo "FAIL heat"; exit 1; fi
