#!/usr/bin/env bash
# Settings → Dynamic Island, the cards of 2026-12-27 (General, Pop-ups, Battery and timer, Calls and privacy, Cards on the
# open island, Animations, Advanced), at the page's real width (486) against stand-in settings: every button writes its own setting,
# Reset needs two taps, Advanced is closed until tapped, nothing moves while the window is behind. Also checks the page uses them
# and rosa's old sections are gone. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/islandpage.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi/notchevents"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/settingspages" "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"; cp "$qs_root/qi/yemi/notchevents/notchevents.js" "$tmp/qi/yemi/notchevents/"
mkdir -p "$tmp/qi/yemi/notchpower"; cp "$qs_root/qi/yemi/notchpower/notchpower.js" "$tmp/qi/yemi/notchpower/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
# the stand-in starts from rosa's own defaults
python3 - "$qs_root/qi/rosa/services/IslandConfig.qml" "$tmp/defaults.js" <<'P'
import re, sys
s = open(sys.argv[1]).read(); body = s[s.index('readonly property var spec: ({') + 29:]; body = body[:body.index('\n    })') + 6]
open(sys.argv[2], 'w').write('.pragma library\nvar SPEC = ' + body.strip() + ';\nfunction all() { var o = {}; for (var k in SPEC) o[k] = SPEC[k].def; return o }\n')
P
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/settingspages" as SP
import "qi/yemi/settingspages/islandpage.js" as P
import "singletons" as S
import "defaults.js" as Def
ShellRoot {
    id: root
    QtObject { id: cfg; property var vals: Def.all(); property int resets: 0
        function s(n) { return vals[n] }
        function setStyle(n, v) { var o = Object.assign({}, vals); o[n] = v; vals = o }
        function reset() { resets++; vals = Def.all() } }
    QtObject { id: prefs; property bool sfxEnabled: false; property bool weatherEnabled: false; function set(k, v) { prefs[k] = v } }
    QtObject { id: bar; property bool notchVisible: true }
    property int weatherOpened: 0
    property string batteryOpened: ""
    FloatingWindow {
        implicitWidth: 530; implicitHeight: 2900; color: "#17181b"
        Rectangle { id: shot; width: 530; height: 2900; color: "#17181b"
            Column { id: all; x: 22; y: 22; width: 486; spacing: 14
                SP.GeneralCard { id: gen; width: 486; config: cfg; prefs: prefs; topbar: bar; onOpenWeather: root.weatherOpened++ }
                SP.BatteryTimerCard { id: bat; width: 486; onOpenPage: page => root.batteryOpened = page }
                SP.PopupsCard { id: pop; width: 486; config: cfg; prefs: prefs; front: false }
                SP.CallsCard { id: calls; width: 486; config: cfg; front: false }
                SP.OpenIslandCard { id: cards; width: 486 }
                SP.AnimationsCard { id: anim; width: 486; config: cfg; front: false }
                SP.AdvancedCard { id: adv; width: 486; config: cfg; screens: 1 } } }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; var k = item.children || []; for (var i = 0; i < k.length; i++) { var x = find(k[i], name); if (x) return x } return null }
    function tap(item, who) { if (item) for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0 && item.data[i].enabled) { item.data[i].tapped(null, Qt.LeftButton); return } bad.push("cannot tap " + who) }
    function sw(card, label) { var i = find(card, "switch-" + label); tap(i, label) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    // run f and say exactly which settings changed
    function changes(f) { var a = JSON.stringify(cfg.vals), was = JSON.parse(a); f(); return Object.keys(cfg.vals).filter(k => cfg.vals[k] !== was[k]).sort().join() }
    function want(who, got, exp) { if (got !== exp) bad.push(who + ": " + got + " instead of " + exp) }
    property var bad: []
    property var shownBefore: null
    property int step: 0
    property var steps: [
        () => { snap("page-1"); root.shownBefore = anim.wide;
            want("show the island off", changes(() => sw(gen, "Show the island")), "enabled"); if (bar.notchVisible) bad.push("notchVisible stayed on");
            cfg.setStyle("dashboardEnabled", false); want("show the island on", changes(() => sw(gen, "Show the island")), "dashboardEnabled,enabled");
            sw(gen, "Island sounds"); if (!prefs.sfxEnabled) bad.push("sounds not on");
            tap(find(gen, "weatherLink"), "weather"); if (root.weatherOpened !== 1) bad.push("weather settings did not open");
            tap(find(bat, "batteryLink"), "battery messages"); if (root.batteryOpened !== "island-battery") bad.push("battery messages did not open: " + root.batteryOpened);
            for (var p of [["Battery next to the clock", "islandRestBattery"], ["Smart battery", "islandRestSmartBattery"], ["Red last 10 seconds", "islandRestTimerUrgent"]]) {
                var was = S.Flags[p[1]]; sw(bat, p[0]); if (S.Flags[p[1]] === was) bad.push(p[0] + " did not switch") } },
        () => { for (var e of P.events()) { var t = find(pop, "event-" + e.id); if (!t) { bad.push("no tile " + e.id); continue }
                if (t.width < 130 || t.x + t.width > t.parent.width + 1) bad.push("tile does not fit: " + e.id);
                var before = t.checked, c = changes(() => tap(t, e.id));
                if (e.id !== "weather") want(e.id, c, e.keys.slice().sort().join());
                if (t.checked === before) bad.push(e.id + " did not change"); }
            if (!prefs.weatherEnabled) bad.push("weather alerts not on");
            if (pop.shown.id !== "weather" || find(pop, "popupWords").text !== "Rain in 20 min") bad.push("the strip does not show the last tap");
            want("stay long", changes(() => tap(find(find(pop, "popupStay"), "choice-long"), "long")), "autoWideMs,dwellMs") },
        () => { snap("page-2");
            want("wave", changes(() => tap(find(calls, "call-wave"), "wave")), "voiceClassic"); if (!find(calls, "call-wave").on) bad.push("Wave is not lit");
            want("side", changes(() => tap(find(find(calls, "callPlace"), "choice-minimized"), "side")), "voiceLayout");
            want("incoming", changes(() => sw(calls, "Incoming calls")), "srcCall,voiceIncoming"); want("time", changes(() => sw(calls, "Call time")), "voiceDuration");
            want("buttons", changes(() => sw(calls, "Call buttons")), "voiceControls"); want("dot", changes(() => sw(calls, "Privacy dot")), "privacy");
            for (var c of P.CARDS) { tap(find(cards, "card-" + c.flag), c.flag); if (S.Flags[c.flag] !== false) bad.push(c.name + " did not turn off") } },
        () => { if (!find(anim, "motion-full").on) bad.push("Full is not lit at first");
            changes(() => tap(find(anim, "motion-minimal"), "minimal")); if (cfg.vals.jelly || cfg.vals.goo || !find(anim, "motion-minimal").on) bad.push("Minimal was not written");
            tap(find(anim, "motion-calm"), "calm"); if (cfg.vals.jelly || !cfg.vals.goo || anim.pick !== "calm") bad.push("Calm was not written");
            cfg.setStyle("sparks", true); if (anim.pick !== "" || anim.title === "Animations") bad.push("a mix by hand is not said");
            if (find(adv, "align").visible || find(adv, "reset").visible) bad.push("Advanced is open at first"); tap(find(adv, "advancedHead"), "advanced") },
        () => { cfg.vals = Def.all(); for (var c of P.CARDS) S.Flags[c.flag] = true }, () => snap("page-3"),
        () => { if (!find(adv, "align").visible || find(adv, "whichScreen").visible) bad.push("Advanced shows the wrong rows");
            adv.screens = 2; if (!find(adv, "whichScreen").visible) bad.push("no screen choice with two screens");
            want("left", changes(() => tap(find(find(adv, "align"), "choice-left"), "left")), "align");
            want("shift", changes(() => find(adv, "shift").moved(40)), "offsetX"); for (var gone of ["closedHeight", "closedWidth"]) if (find(adv, gone)) bad.push("the closed size can be changed: " + gone);
            tap(find(adv, "resetKey"), "reset"); if (cfg.resets) bad.push("one tap reset the island");
            tap(find(adv, "resetKey"), "reset"); if (cfg.resets !== 1 || cfg.vals.align !== "center") bad.push("two taps did not reset") },
        () => { if (anim.wide !== root.shownBefore) bad.push("a card moves while the window is behind"); anim.front = true; pop.front = true; root.shownBefore = pop.shown.id },
        () => {}, () => {}, () => {}, () => {},
        () => { if (pop.shown.id === root.shownBefore) bad.push("the strip does not go round in front");
            console.log("RESULT ISLANDPAGE " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 600; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/|settingspages/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin|Binding loop' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT ISLANDPAGE ok'; then
    printf '%s\n' "$log" | grep 'RESULT ISLANDPAGE' || printf '%s\n' "$log" | tail -20
    fail=1
fi
r="$qs_root/qi/ui/settings/pages/RosaPage.qml"
for c in General BatteryTimer Popups Calls OpenIsland Animations Advanced; do
    grep -qE "YemiCards\.${c}Card \{ Layout\.fillWidth: true; visible: root\.islandOn" "$r" || { echo "the page does not use ${c}Card (run qi/tools/qi-yemi.py)"; fail=1; }
done
! grep -qE 'ContentSection *\{|ConfigSwitch|advancedOptions' "$r" || { echo "an old section is still on the Dynamic Island page"; fail=1; }
[ "$fail" = 0 ] && echo "PASS islandpage" || { echo "FAIL islandpage"; exit 1; }
