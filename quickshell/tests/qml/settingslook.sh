#!/usr/bin/env bash
# Settings in look A on the shell's one look (owner, 2026-12-26): the Dynamic Island page's own sections
# (qi/yemi/settingspages/IslandSettings.qml), built from the shared parts (quickshell/look/), against a stand-in for
# the settings: picking a look, the material and the notification pop-up writes them, a card switch turns a card's
# Extensions icon off, an unknown value shows the default. Also checks the Settings window is patched for look A
# (the stage, the sidebar card, lifted cards, dark, island first, opening on the island page). SHOT=<dir> saves it.
#   bash quickshell/tests/qml/settingslook.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/settingspages" "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/settingspages" as SP
ShellRoot {
    id: root
    QtObject { id: flags
        property string islandMaterial: "dynamic"
        property string islandNotifLook: "apps"
        property string islandNotifPop: "drop"
        property string islandTrayLook: "nonsense"
        property string islandWifiLook: "radar"
        property bool islandDisplayCard: true
        property bool islandWifiCard: true }
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 980; color: "#17181b"
        Rectangle { id: shot; width: 760; height: 980; color: "#17181b"
            SP.IslandSettings { id: page; x: 22; y: 22; width: 716; flags: flags } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { if (!item) return false; for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0) { item.data[i].tapped(null, Qt.LeftButton); return true } return false }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { ["yemiIslandMaterial", "yemiIslandLooks", "yemiIslandPop", "yemiIslandCards"].forEach(n => { if (!find(page, n)) bad.push("missing " + n) });
                var tray = find(page, "look-islandTrayLook"); if (!tray || tray.current !== "big") bad.push("an unknown tray look does not show the default: " + (tray && tray.current));
                var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/settings-island.png")) },
        () => { if (!tap(find(find(page, "look-islandNotifLook"), "choice-stacks"))) bad.push("no Stacks choice") },
        () => { if (flags.islandNotifLook !== "stacks") bad.push("picking Stacks did not write it: " + flags.islandNotifLook);
                if (find(page, "look-islandNotifLook").current !== "stacks") bad.push("the chosen look is not lit");
                tap(find(find(page, "yemiIslandMaterial"), "choice-solid")) },
        () => { if (flags.islandMaterial !== "solid") bad.push("material not written: " + flags.islandMaterial);
                tap(find(find(page, "look-islandNotifPop"), "choice-glance")) },
        () => { if (flags.islandNotifPop !== "glance") bad.push("pop-up not written: " + flags.islandNotifPop);
                var sw = find(find(page, "card-islandWifiCard"), "switch-Wi-Fi"); if (!sw || !tap(sw)) bad.push("no Wi-Fi card switch") },
        () => { if (flags.islandWifiCard !== false) bad.push("the Wi-Fi card switch did not turn it off");
                if (find(find(page, "card-islandWifiCard"), "switch-Wi-Fi").checked) bad.push("the switch still shows on") },
        () => { console.log("RESULT SETTINGSLOOK " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 400; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/|settingspages/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT SETTINGSLOOK ok'; then
    printf '%s\n' "$log" | grep 'RESULT SETTINGSLOOK' || printf '%s\n' "$log" | tail -20
    fail=1
fi
w="$qs_root/qi/settingsapp/SettingsWindow.qml"
grep -qF 'QsSingletons.Look.stage /* YEMI-Shell: look A' "$w" && grep -qF "objectName:'yemiSidebarCard'" "$w" && grep -qF "Theme.modeOverride='dark'" "$w" \
  && grep -qF "|| 'island' /* YEMI-Shell: opens on the Dynamic Island page */" "$w" \
  && grep -qF 'LookParts.Card{anchors.fill:parent;z:-1' "$qs_root/qi/settingsapp/SettingsCard.qml" \
  && grep -qF "['island'],['account']," "$qs_root/qi/services/SettingsCatalog.qml" \
  && grep -qF 'YemiSettings.IslandSettings' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  && grep -qF 'property string modeOverride' "$qs_root/qi/services/Theme.qml" \
  || { echo "the Settings window is not patched for look A (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS settingslook" || { echo "FAIL settingslook"; exit 1; }
