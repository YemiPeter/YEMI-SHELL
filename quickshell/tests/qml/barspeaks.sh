#!/usr/bin/env bash
# The bar's controls button says what changed (owner, 2026-12-28; docs/BAR.md, step 2; services/BarSpeech.qml, qi/yemi/bar/speak.js,
# BarSpeaker.qml), on the real bar with pretend devices, network and battery, beside rosa's real island.
#  - a small window opens, always the same size; the icons and the date stay where they are; the words slide in on the right, rest, and go
#    out on the left, twice, a low battery three times; then it is as wide as before;
#  - one after another, once each while others wait; a low battery first; 5 % comes back after a minute;
#  - a press opens the card it is about, a press when it says nothing opens the controls; open, only a low battery is said;
#  - on the Mac style the island says a low battery and the charger going in too, nothing else; it says all of it when the button is switched off or in the
#    island style; behind the open island a low battery waits;
#  - without movement the words stand still, one after another when they do not fit; the panel opens on the card.
# Throwaway home. SHOT=<dir> saves pictures.
#   bash quickshell/tests/qml/barspeaks.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
# the island's own window needs a real desktop: the copy goes without it, all of its logic stays
python3 -I - "$tmp/q/qi/rosa/overlays/Island.qml" <<'PY'
import sys
s = open(sys.argv[1]).read(); a = s.rindex("    Variants {\n        model: Quickshell.screens"); assert "IslandWindow" in s[a:]
open(sys.argv[1], "w").write(s[:a] + "}\n")
PY
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import Quickshell
import qs.qi.rosa.overlays as Rosa
import qs.qi.rosa.services as RosaSvc
import "qi/yemi/bar" as YemiBar
import "qi/yemi/notchshow" as Show
import "qi/yemi/barpanel" as Panel
import "qi/yemi/bar/speak.js" as S
import "tests/qml/fakes" as Fakes
import "services" as Svc
import "singletons"
ShellRoot {
    id: root
    property var bad: []
    Fakes.BarStandIns { id: m }
    Fakes.BarStandIns { id: m2 }
    Rosa.Island { id: hub }
    Show.ShowFeed { id: feed; hub: hub }       // what the closed island shows, by its real rules
    QtObject { id: host; property var screen: ({ name: "TEST-1" }) }
    FloatingWindow {
        id: w; implicitWidth: 1920; implicitHeight: 700; color: "#33586b"
        Rectangle { id: shot; width: 1920; height: 700; color: "#33586b"
            Item { width: 1920; height: 44; YemiBar.Bar { id: bar; hostWindow: host; model: m; apps: QtObject { property var apps: [] } } }
            Rectangle { x: 10; y: 60; width: 400; height: 36; color: "transparent"; YemiBar.ControlsButton { id: still; model: m2; moving: false; barInk: "#e8e8ec"; backed: true } }
            Rosa.IslandPill { id: pill; x: 900; y: 60; height: 36; maxWidth: 400; kind: "clock" }
            Panel.BarPanel { id: panel; x: 1400; y: 60; model: m2; opened: false; card: "bluetooth" }
        }
        TestCase { id: tc; when: false }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    readonly property var key: find(bar, "bar-controls")
    readonly property var words: find(key, "bar-speaker")
    readonly property var speech: Svc.BarSpeech
    function is(what, a, b) { var x = Array.isArray(a) ? a.join(", ") : a, y = Array.isArray(b) ? b.join(", ") : b; if (x !== y) bad.push(what + ": " + x + ", not " + y) }
    readonly property var line: find(key, "speakLine")
    function said(what, text) { is(what, S.words(speech.now), text); is(what + ", written", ["speakBefore", "speakName", "speakAfter", "speakValue"].map(n => find(key, n).text).filter(t => t).join(" "), text) }
    function spot(name) { return Math.round(find(bar, name).mapToItem(shot, 0, 0).x) }
    function spots() { return ["bar-wifi", "bar-battery", "menubar-date"].map(spot) }
    function clear() { while (speech.list.length) speech.next() }
    function dev(on, name, kind, level) { Svc.BtEvents.fake(on ? "connect" : "disconnect", name, kind || "audio-headset", level === undefined ? 0.8 : level, "") }
    function net(kind, name) { Svc.NetEvents.fake(kind, name || "", "", 80, "5 GHz", 0) }
    function isle(what, kind) { is("the island: " + what, hub.kind === "clock" ? "" : hub.kind, kind) }
    property int overs: 0
    Connections { target: still; function onSaid(item) { root.overs++ } }
    function shows() { return ["speakBefore", "speakName", "speakAfter", "speakValue"].map(n => find(still, n)).filter(t => t.visible).map(t => t.text).join(" ") }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/speaks-" + n + ".png")) }
    property real quiet: 0
    property var at: []
    property real began: 0
    property var film: []
    Timer { interval: 16; repeat: true; running: true; onTriggered: { if (root.key) root.film.push([root.key.implicitWidth, root.line.x, !!root.speech.now]) } }
    // [how long to wait first, what then]
    property var steps: [
        [100, () => { Svc.PowerAlerts.fake(64, 0) }],
        [4200, () => { clear(); hub.dismiss(); net("connected", "Studio"); clear() }],
        [900, () => { quiet = key.implicitWidth; at = spots(); is("nothing to say", [speech.now, words.visible], [null, false]); isle("nothing", ""); is("seen", speech.seen, true);
                film = []; began = Date.now(); dev(true, "TWS") }],
        [1000, () => { said("a device", "TWS connected 80%"); is("the rest stays where it is", spots(), at); is("a small window", Math.round(key.implicitWidth - quiet), S.ROOM + 10); is("the words are at rest", line.x, 0); snap("device"); isle("a device", "");
                if (!/^TWS connected 80%\. Controls: /.test(key.Accessible.name)) bad.push("a screen reader hears " + key.Accessible.name) }],
        [6800, () => { is("said", speech.now, null); is("as before", [key.implicitWidth, words.visible], [quiet, false]); var w = film.map(f => f[0]), x = film.filter(f => f[2]).map(f => f[1]), long = words.long;
                if (Math.max(...w) < quiet + S.ROOM + 11) bad.push("it does not spring: " + Math.max(...w)); if (Math.min(...w) > quiet - 1) bad.push("it does not spring back: " + Math.min(...w)); if (Math.max(...w) > quiet + S.ROOM + 24) bad.push("too wide: " + Math.max(...w));
                // from the right edge, all the way out on the left, twice
                var ins = 0; for (var i = 1; i < x.length; i++) if (x[i] > x[i - 1] + 20) ins++; is("how often it goes by", ins + 1, 2); if (Math.max(...x) < S.ROOM * 0.8 || Math.min(...x) > -long + 8) bad.push("it does not go all the way: " + Math.max(...x) + " to " + Math.min(...x) + " of " + long);
                // two devices at the same moment, and more: once each
                dev(true, "TWS"); dev(true, "MX", "input-mouse", -1); net("switched", "Library"); is("they wait", speech.list.length, 3) }],
        [700, () => { said("the first of three", "TWS connected 80%"); is("in a hurry", key.hurry, true); film = [] }],
        [3000, () => { said("the second", "MX connected"); if (Math.min(...film.map(f => f[0])) < quiet + S.ROOM) bad.push("it closed in between"); speech.next() }],
        [900, () => { said("the third", "Joined Library"); isle("three things", "");
                // Wi-Fi drops and is back at once: one thing, never a queue
                net("disconnected", "Library"); net("connected", "Library"); is("to and fro", speech.list.length, 1); clear();
                dev(true, "The living room's very long and rather silly speaker name", "audio-card") }],
        [900, () => { var n = find(key, "speakName"); is("a long name is there", [line.x, line.opacity], [0, 1]); is("a long name", [n.truncated, find(key, "speakAfter").truncated, Math.round(key.implicitWidth - quiet)], [true, false, S.ROOM + 10]); snap("long"); clear();
                // a low battery goes first; charging takes its place
                dev(true, "TWS"); Svc.PowerAlerts.fake(20, 0) }],
        [900, () => { said("a low battery first", "Battery low 20%"); is("red", String(find(key, "speakValue").color), String(words.alarm)); snap("low"); isle("a low battery", "low"); Svc.PowerAlerts.fake(20, 1) }],
        [900, () => { is("charging", speech.list.map(S.words).sort(), ["Charging 20%", "TWS connected 80%"]); clear(); Svc.PowerAlerts.fake(100, 1) }],
        [900, () => { said("full", "Fully charged"); isle("the charger", "power"); clear(); Svc.PowerAlerts.fake(5, 0) }],
        // 5 %: a press opens the battery's card and it is quiet for a minute
        [900, () => { said("5 %", "Plug in now 5%"); is("it is no longer in the queue", speech.list.length, 0); isle("5 %", "low"); Svc.PowerAlerts.fake(4, 0) }],
        [60, () => { said("4 %", "Plug in now 4%"); is("it goes on, not from the start", line.x < S.ROOM * 0.8, true); Svc.BarControls.open("x", ""); is("open, a low battery is still said", !!speech.now, true); Svc.BarControls.close(); tc.mouseClick(key, 20, 18) }],
        [500, () => { is("the battery's card", [Svc.BarControls.opened, Svc.BarControls.card, speech.now], [true, "battery", null]); dev(true, "TWS"); net("connected", "Studio"); is("open, the rest is not said", [speech.list.length, speech.now], [0, null]);
                Svc.BarControls.close(); Svc.PowerAlerts.fake(64, 1); Svc.PowerAlerts.fake(64, 0); clear(); net("noInternet", "Studio") }],
        [900, () => { said("no internet", "No internet"); is("the island does not hold it", feed.going.held, false); snap("no-internet"); tc.mouseClick(key, key.width - 20, 18); is("the Wi-Fi card", [Svc.BarControls.opened, Svc.BarControls.card, speech.now], [true, "wifi", null]); Svc.BarControls.close(); net("connected", "Studio"); clear() }],
        [600, () => { is("nothing any more", speech.now, null); tc.mouseClick(key, 20, 18); is("a press opens the controls", [Svc.BarControls.opened, Svc.BarControls.card], [true, ""]); tc.mouseClick(key, 20, 18); is("another closes them", Svc.BarControls.opened, false);
                // behind the open island a low battery waits until it can be read
                bar.overviewVisible = true; is("behind", [speech.seen, speech.waits], [true, true]); speech.lifeMs = 300; Svc.PowerAlerts.fake(20, 0) }],
        [1000, () => { is("it waited", S.words(speech.now), "Battery low 20%"); var i = speech.now; key.said(i); is("and went by unseen", speech.now === i, true); speech.lifeMs = 14000; bar.overviewVisible = false; key.said(i); is("seen now", speech.list.length, 0); Svc.PowerAlerts.fake(64, 1); Svc.PowerAlerts.fake(64, 0); clear();
                // the bar is hidden: the island says it
                hub.dismiss(); bar.anchors.topMargin = -44; is("hidden", speech.seen, false); dev(true, "TWS"); isle("hidden, a device", ""); Svc.PowerAlerts.fake(10, 0) }],
        [200, () => { isle("hidden, a low battery", "low"); hub.dismiss(); Svc.PowerAlerts.fake(5, 0) }],
        [200, () => { hub.dismiss(); isle("hidden, 5 % stays", "low"); bar.anchors.topMargin = 0; }],
        [200, () => { isle("the bar is back", "low"); said("and says it", "Plug in now 5%"); Svc.PowerAlerts.fake(64, 1); Svc.PowerAlerts.fake(64, 0); clear(); hub.dismiss();
                // the button is switched off in Settings: the island has it all
                Flags.barControls = false; is("no button, nothing said", speech.now, null); dev(true, "TWS"); isle("no button, a device", "bt"); hub.dismiss(); net("connected", "Studio"); isle("no button, the network", "net"); hub.dismiss();
                Svc.PowerAlerts.fake(64, 1); isle("no button, the charger", "power"); hub.dismiss(); net("noInternet", "Studio"); hub.dismiss(); is("no button, no internet", feed.going.held, true); Svc.PowerAlerts.fake(5, 0); isle("no button, 5 %", "low"); is("still nothing on the bar", speech.list.length, 0);
                Svc.PowerAlerts.fake(64, 1); hub.dismiss(); net("connected", "Studio"); hub.dismiss(); Flags.barControls = true; Flags.barStyle = "island" }],
        [100, () => { dev(true, "TWS"); isle("used alone, a device", "bt"); hub.dismiss(); Svc.PowerAlerts.fake(64, 0); isle("used alone, the charger", "power"); hub.dismiss(); is("used alone, the bar is quiet", [speech.now, speech.list.length], [null, 0]); Flags.barStyle = "mac";
                // without movement
                quiet = still.implicitWidth; still.saying = S.radio("wifi", false); is("no movement: there at once", still.implicitWidth, quiet + S.ROOM + 10); is("no movement: all of it fits", shows(), "Wi-Fi off"); still.saying = S.device({ name: "TWS", battery: 0.8 }, true); is("no movement: the first", [shows(), find(still, "speakLine").x], ["TWS", 0]) }],
        [1500, () => { is("no movement: the next", shows(), "connected") }],
        [1300, () => { is("no movement: the last", shows(), "80%") }],
        [1300, () => { is("no movement: over", overs, 1); still.saying = null; is("no movement: gone at once", still.implicitWidth, quiet);
                // the panel opens on its card, and the next time on the controls
                panel.opened = true; is("the panel's card", panel.page, "bluetooth"); panel.opened = false; panel.card = ""; panel.opened = true; is("the panel", panel.page, "") }]
    ]
    property int step: 0
    Timer { id: go; interval: 50; running: true; onTriggered: {
        if (root.step > 0) { try { root.steps[root.step - 1][1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) } }
        if (root.step < root.steps.length) { interval = root.steps[root.step++][0]; restart() }
        else { console.log(root.bad.length ? "BARSPEAKS FAIL " + root.bad.join(" | ") : "BARSPEAKS PASS"); Qt.quit() } } }
}
QML
out="$(HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 \
    timeout 60 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "BARSPEAKS PASS" || { printf '%s\n' "$out" | tail -25 | cut -c1-2500; fail=1; }
printf '%s\n' "$out" | grep -E "yemi/bar/|yemi/barpanel|BarSpeech|IslandSources|overlays/Island" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop" && fail=1
# what needs the real desktop: a full-screen app covers the bar, and the island comes out over it for a low battery
grep -q 'PrivacyPresentation.fullscreen(screen.name) ? ""' "$qs_root/qi/yemi/bar/Bar.qml" || { echo "a full-screen app does not count as covering the bar"; fail=1; }
grep -q 'fullscreen(win.modelData.name) && !(IslandConfig.besideBar && win.hub.kind === "low")' "$qs_root/qi/rosa/overlays/IslandWindow.qml" || { echo "the island does not come out for a low battery"; fail=1; }
# what feeds the services stays, whoever says it
grep -q 'QsSvc.NetEvents.moved(' "$qs_root/qi/rosa/overlays/IslandSources.qml" && grep -q 'QsSvc.NetEvents.vpn(' "$qs_root/qi/rosa/overlays/IslandSources.qml" || { echo "nothing tells NetEvents what changed"; fail=1; }
[ "$fail" = 0 ] && echo "barspeaks: ok"
exit "$fail"
