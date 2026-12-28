#!/usr/bin/env bash
# Runs the REAL services/SystemUsage.qml with the island's SystemStats adapter
# and checks the CPU and memory history sparklines actually receive samples
# (the service grows those arrays in place, so it must signal the change).
#   bash quickshell/tests/qml/island-stats.sh     exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules/island" "$tmp/services" "$tmp/singletons"
cp "$qs_root/modules/island/services/SystemStats.qml" "$tmp/modules/island/"
echo "singleton SystemStats 1.0 SystemStats.qml" > "$tmp/modules/island/qmldir"
sed -i 's|"../../../services"|"../../services"|' "$tmp/modules/island/SystemStats.qml"
cp "$qs_root/services/SystemUsage.qml" "$tmp/services/"
echo "singleton SystemUsage 1.0 SystemUsage.qml" > "$tmp/services/qmldir"
cp "$here/fakes/singletons/"* "$tmp/singletons/"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island"
ShellRoot {
    property int cpuSeen: 0
    property int memSeen: 0
    Connections {
        target: SystemStats
        function onCpuHistoryChanged() { cpuSeen = SystemStats.cpuHistory.length; }
        function onMemoryHistoryChanged() { memSeen = SystemStats.memoryHistory.length; }
    }
    Timer {
        interval: 5000; running: true
        onTriggered: {
            console.log("RESULT " + (cpuSeen > 0 ? "PASS" : "FAIL") + " cpu history reaches the adapter (" + cpuSeen + ")");
            console.log("RESULT " + (memSeen > 0 ? "PASS" : "FAIL") + " memory history reaches the adapter (" + memSeen + ")");
            console.log("RESULT DONE bad=" + ((cpuSeen > 0 ? 0 : 1) + (memSeen > 0 ? 0 : 1)));
            Qt.quit();
        }
    }
}
QML
out="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "RESULT" | sed 's/^.*RESULT //')"
printf '%s\n' "$out"
printf '%s\n' "$out" | grep -q '^DONE bad=0$'
