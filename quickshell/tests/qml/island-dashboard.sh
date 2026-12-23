#!/usr/bin/env bash
# The island dashboard (docs/ISLAND-DASHBOARD.md): its view loads against fakes of the shell's services,
# and step 1's top row is there: the Home tab (selected, with its name), the battery pill with the
# percentage, the Settings button and the reveal arrow, plus an empty body.
#   bash quickshell/tests/qml/island-dashboard.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/modules" "$tmp/singletons" "$tmp/services"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/." "$tmp/" 2>/dev/null || true

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/components"
import "modules/island/services"
import "modules/pill/Singletons" as FakePill
ShellRoot {
    FloatingWindow {
        implicitWidth: 900; implicitHeight: 420
        DashboardView { id: dash; anchors.fill: parent }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        if (!item) return out;
        if (item.text !== undefined && typeof item.text === "string") out.push(item.text);
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    Timer {
        interval: 1500; running: true
        onTriggered: {
            FakePill.Battery.present = true; FakePill.Battery.pct = 57;
            var bad = [];
            ["dashboardTabs", "dashboardTabHome", "dashboardChecks", "dashboardBattery", "dashboardSettings",
             "dashboardReveal", "dashboardBody"].forEach(function (n) { if (!find(dash, n)) bad.push("missing " + n); });
            var home = find(dash, "dashboardTabHome");
            if (home && texts(home, []).indexOf("Home") < 0) bad.push("Home tab has no name");
            if (dash.activeTab !== "home") bad.push("Home is not selected");
            Qt.callLater(function () {
                var all = texts(find(dash, "dashboardBattery"), []);
                if (all.indexOf("57%") < 0) bad.push("battery pill shows " + JSON.stringify(all));
                var body = find(dash, "dashboardBody");
                if (!body || body.children.length !== 0) bad.push("body is not empty in step 1");
                console.log("RESULT DASHBOARD " + (bad.length ? "bad " + bad.join("; ") : "ok"));
                Qt.quit();
            });
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT DASHBOARD ok'; then
    printf '%s\n' "$log" | grep 'RESULT DASHBOARD' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
echo "DONE bad=0"
