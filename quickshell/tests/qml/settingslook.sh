#!/usr/bin/env bash
# The shell's one look (singletons/Look.qml) and its shared parts (quickshell/look/; owner, 2026-12-26, redrawn 2026-12-28) with
# real presses: a row that is a switch flips once, pressed on the switch or on its words, and with Space; a pick and a link are
# reported; what sits at a row's right end has its own press; a row that is off does nothing; the choices of a Choice light up;
# a slider follows the press and stays within its limits. Also checks the Settings window's frame (the stage, the sidebar card,
# Bar & Island first and opened first) and that the imported pages are left as they are. SHOT=<dir> saves the parts.
#   bash quickshell/tests/qml/settingslook.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import "look" as Look
ShellRoot {
    id: root
    property var said: []
    property bool on: true
    property string picked: "apps"
    property real size: 600
    FloatingWindow {
        implicitWidth: 530; implicitHeight: 460; color: "#17181b"
        Rectangle { id: shot; width: 530; height: 460; color: "#17181b"
            Look.Section { id: sec; x: 22; y: 22; width: 486; title: "Parts"
                Look.SettingRow { id: flip; label: "Wi-Fi"; note: "On or off"; checked: root.on; onToggled: v => { root.on = v; root.said.push("flip") }
                    Look.Key { id: end; label: "End"; onPressed: root.said.push("end") } }
                Look.SettingRow { id: one; kind: "pick"; label: "Light"; checked: true; onPressed: root.said.push("pick") }
                Look.SettingRow { id: open; kind: "link"; label: "Colours"; value: "Wallpaper"; onPressed: root.said.push("link") }
                Look.SettingRow { id: dead; label: "Not now"; enabled: false; onToggled: root.said.push("dead") }
                Look.Choice { id: choice; label: "Notifications"; note: "How they arrive"; options: [{ key: "apps", label: "Apps" }, "stacks"]; current: root.picked; onPicked: key => root.picked = key }
                Look.Slider { id: slide; label: "Width"; unit: "px"; from: 600; to: 1400; step: 20; value: root.size; onMoved: v => root.size = v } } }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function heard(what) { if (said.join() !== what) bad.push("heard '" + said.join() + "', not '" + what + "'"); said = [] }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/look-parts.png"));
                if (sec.implicitHeight < 380) bad.push("the section does not hold its parts: " + sec.implicitHeight); tc.mouseClick(flip, 30) },
        () => { heard("flip"); if (root.on) bad.push("a press on the switch did not flip it"); tc.mouseClick(flip, 160) },
        () => { heard("flip"); if (!root.on) bad.push("a press on the words did not flip it"); flip.forceActiveFocus(); tc.keyClick(Qt.Key_Space) },
        () => { heard("flip"); tc.keyClick(Qt.Key_Tab); if (!end.activeFocus) bad.push("Tab stops at the switch inside the row"); tc.mouseClick(end) }, () => { heard("end"); tc.mouseClick(one) }, () => { heard("pick"); tc.mouseClick(open) },
        () => { heard("link"); if (find(open, "value").text !== "Wallpaper") bad.push("a link does not say what is in use"); tc.mouseClick(dead) },
        () => { heard(""); tc.mouseClick(find(choice, "choice-stacks")) },
        () => { if (root.picked !== "stacks" || !find(choice, "choice-stacks").lit || find(choice, "choice-apps").lit) bad.push("a choice did not light up: " + root.picked);
                var t = find(slide, "sliderTrack"); tc.mouseClick(t, t.width / 2) },
        () => { if (root.size !== 1000 || find(slide, "sliderValue").text !== "1000 px") bad.push("the slider went to " + root.size); if (slide.snap(9999) !== 1400 || slide.snap(733) !== 740) bad.push("the slider leaves its steps")
                console.log("RESULT SETTINGSLOOK " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 120; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT SETTINGSLOOK ok'; then
    printf '%s\n' "$log" | grep 'RESULT SETTINGSLOOK' || printf '%s\n' "$log" | tail -20
    fail=1
fi
w="$qs_root/qi/settingsapp/SettingsWindow.qml"
grep -qF 'QsSingletons.Look.stage /* YEMI-Shell: look A' "$w" && grep -qF "objectName:'yemiSidebarCard'" "$w" \
  && grep -qF "|| 'bar-island' /* YEMI-Shell: opens on Bar & Island */" "$w" \
  && grep -qF "['bar-island'],['account']," "$qs_root/qi/services/SettingsCatalog.qml" \
  || { echo "the Settings window's frame is not patched (run qi/tools/qi-yemi.py)"; fail=1; }
# a slider never takes the mouse wheel (the page scrolls; it once pushed the owner's open size to the minimum)
! grep -q 'WheelHandler' "$qs_root/look/Slider.qml" || { echo "look/Slider.qml takes the wheel"; fail=1; }
# the imported pages are the owner's to design: no look-A change inside them
! grep -qF 'YEMI-Shell: look A' "$qs_root/qi/settingsapp/SettingsCard.qml" && ! grep -qF 'modeOverride' "$w" \
  || { echo "a page was changed: the pages stay as they are"; fail=1; }
[ "$fail" = 0 ] && echo "PASS settingslook" || { echo "FAIL settingslook"; exit 1; }
