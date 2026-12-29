#!/usr/bin/env bash
# The shell's one look (singletons/Look.qml) and its shared parts (quickshell/look/; owner, 2026-12-26): a Choice
# lights the chosen pill and reports a pick, a Toggle and a SwitchTile report a flip, a Section holds them on a lifted
# Card. Also checks the Settings window's frame is patched for look A (the stage, the sidebar card, the island first and
# opened first) and that the pages are left as they are (the owner designs them). SHOT=<dir> saves the parts.
#   bash quickshell/tests/qml/settingslook.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import QtQuick.Layouts
import Quickshell
import "look" as Look
ShellRoot {
    id: root
    property string picked: "apps"
    property bool on: true
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 300; color: "#17181b"
        Rectangle { id: shot; width: 760; height: 300; color: "#17181b"
            Look.Section { id: sec; objectName: "sec"; x: 22; y: 22; width: 716; title: "Parts"; columns: 2
                Look.Choice { id: choice; Layout.fillWidth: true; label: "Notifications"; options: [{ key: "apps", label: "Apps" }, "stacks"]
                              current: root.picked; onPicked: key => root.picked = key }
                Look.SwitchTile { id: tile; label: "Wi-Fi"; checked: root.on; onToggled: v => root.on = v } } }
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
        () => { if (sec.implicitHeight < 80) bad.push("the section does not hold its parts: " + sec.implicitHeight);
                var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/look-parts.png"));
                if (!tap(find(choice, "choice-stacks"))) bad.push("no plain-string choice") },
        () => { if (root.picked !== "stacks") bad.push("a pick was not reported: " + root.picked);
                if (find(choice, "choice-stacks").on !== true || find(choice, "choice-apps").on) bad.push("the chosen pill is not the lit one");
                tap(find(tile, "switch-Wi-Fi")) },
        () => { if (root.on !== false) bad.push("the switch tile did not report the flip");
                if (find(tile, "switch-Wi-Fi").checked) bad.push("the switch still shows on") },
        () => { console.log("RESULT SETTINGSLOOK " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 400; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT SETTINGSLOOK ok'; then
    printf '%s\n' "$log" | grep 'RESULT SETTINGSLOOK' || printf '%s\n' "$log" | tail -20
    fail=1
fi
w="$qs_root/qi/settingsapp/SettingsWindow.qml"
grep -qF 'QsSingletons.Look.stage /* YEMI-Shell: look A' "$w" && grep -qF "objectName:'yemiSidebarCard'" "$w" \
  && grep -qF "|| 'island' /* YEMI-Shell: opens on the Dynamic Island page */" "$w" \
  && grep -qF "['island','bot','menubar'],['account']," "$qs_root/qi/services/SettingsCatalog.qml" \
  || { echo "the Settings window's frame is not patched for look A (run qi/tools/qi-yemi.py)"; fail=1; }
# the cards the owner designed so far (page design A, Stack): card 1 "Island", the desktop style as choice buttons, no
# island choice (the Original Island is parked)
r="$qs_root/qi/ui/settings/pages/RosaPage.qml"
grep -qF 'objectName: "yemiIslandCard"' "$r" && grep -qF 'objectName: "yemiBarStyle"' "$r" && ! grep -qF 'yemiIslandKind' "$r" && ! grep -qF 'model: ["Island", "Rosa"]' "$r" \
  || { echo "Dynamic Island card 1 is not the owner's design (run qi/tools/qi-yemi.py)"; fail=1; }
# the Pill has no Dynamic Island: the page's island sections show only in the Dynamic Island and Mac styles
grep -qF 'readonly property bool islandOn: QsSingletons.Flags.barStyle !== "pill"' "$r" && [ "$(grep -c 'visible:root.islandOn;\|visible: root.islandOn$\|visible: root.islandOn;' "$r")" -ge 7 ] \
  && grep -qF 'title: "Dynamic Island"' "$r" \
  || { echo "the island sections are not hidden in the Pill style (run qi/tools/qi-yemi.py)"; fail=1; }
# cards the owner dropped (2026-12-26): Media color, Command Center, Automatic hiding
! grep -qE 'title: ?I18n\.tr\("(Media color|Command Center|Automatic hiding)"\)' "$r" || { echo "a dropped card is back on the Dynamic Island page"; fail=1; }
# a slider never takes the mouse wheel (the page scrolls; it once pushed the owner's open size to the minimum)
! grep -q 'WheelHandler' "$qs_root/look/Slider.qml" || { echo "look/Slider.qml takes the wheel"; fail=1; }
# the pages are the owner's to design: no look-A change inside them
! grep -qF 'YEMI-Shell: look A' "$qs_root/qi/settingsapp/SettingsCard.qml" && ! grep -qF 'modeOverride' "$w" \
  || { echo "a page was changed: the pages stay as they are"; fail=1; }
[ "$fail" = 0 ] && echo "PASS settingslook" || { echo "FAIL settingslook"; exit 1; }
