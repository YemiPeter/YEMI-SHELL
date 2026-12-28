#!/usr/bin/env bash
# Settings → Bar & Island (owner, 2026-12-28; docs/BAR.md) in the real Settings window, off-screen, with real presses in a
# throwaway home:
#  - the five tabs, the rows in each, and which are there in every desktop style;
#  - every switch changes its own setting, once per press, and back;
#  - every row with an arrow opens its page, and Back returns to the same tab;
#  - every page: each choice changes its own setting and shows as chosen;
#  - the face page: what happens, steps, seconds, play, repeat, expressions;
#  - the search and the old pages' names open the right tab.
# SHOT=<dir> saves pictures (with the colours of your wallpaper, read only); WIDE=1 opens a wide window.
#   bash quickshell/tests/qml/barisland.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
colours="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell/colors.json"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home/.cache/yemi-shell" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
[ -n "${SHOT:-}" ] && [ -f "$colours" ] && cp "$colours" "$tmp/home/.cache/yemi-shell/"
echo '{"barStyle":"quickintosh","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
# the Settings app's own file with the test in place of its window: Quickshell must see its list of modules
sed '/^ShellRoot {/,$d' "$qs_root/qi-settings.qml" > "$tmp/q/shell.qml"
cat >> "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import qs.qi.services as Svc
import qs.qi.rosa.services as Rosa
import "qi/island-shelf" as Shelf
import "qi/yemi/notchface/faces.js" as F
import "qi/yemi/notchwidgets/notchwidgets.js" as W
import "qi/yemi/barclock/barclock.js" as C
import "qi/yemi/settingspages/barisland.js" as B
import "qi/yemi/settingspages/islandpage.js" as P
ShellRoot {
    id: root
    property var bad: []
    property var fl: null                     // the settings (Flags) as the pages have them: a page's file is loaded by its path and has its own
    readonly property var isl: Rosa.IslandConfig
    readonly property var opt: Svc.ShellConfig.options
    readonly property var list: Svc.SettingsCatalog
    QiSettings.SettingsWindow { id: win; implicitWidth: Quickshell.env("WIDE") ? 1080 : 760; TestCase { id: tc; when: false } }

    function find(item, name) { if (!item) return null; if (item.objectName === name && item.visible) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function has(name) { return !!find(win.contentItem, name) }
    function get(name) { var i = find(win.contentItem, name); if (!i) bad.push("nothing called " + name + " on " + where()); return i }
    function where() { return win.route + (win.route === "bar-island" && has("barIslandTabs") ? "/" + tabs().tab : "") }
    function tabs() { return get("barIslandTabs") }
    // a real press, after scrolling to it
    function press(name, x, y) { var i = get(name); if (!i) return
        for (var v = i.parent; v; v = v.parent) if (v.contentY !== undefined && v.contentHeight > v.height) { v.contentY = Math.max(0, Math.min(v.contentHeight - v.height, i.mapToItem(v.contentItem, 0, 0).y - v.height / 2 + i.height / 2)); break }
        tc.mouseClick(i, x === undefined ? i.width / 2 : x, y === undefined ? i.height / 2 : y) }
    function is(who, got, want) { if (JSON.stringify(got) !== JSON.stringify(want)) bad.push(who + ": " + JSON.stringify(got) + ", not " + JSON.stringify(want)) }
    function rowsOf(tab) { var out = []; for (var t of tabs().all) if (t.id === tab) for (var s of t.sections) for (var r of s.rows) out.push(r); return out }
    function item() { return get("subPage").item }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) for (var c of win.contentItem.children) if (c.radius === 18) c.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }

    // what every switch changes
    readonly property var real: ({
        controls: () => fl.barControls, background: () => fl.barBackground, animated: () => fl.barControlsAnimated,
        hide: () => opt.menuBar.hideMode === "always" && opt.menuBar.autoHide, date: () => opt.topbar.clockTextVisible, clock: () => opt.topbar.clockVisible,
        show: () => opt.topbar.notchVisible && isl.s("enabled"), hover: () => isl.s("shelfOpenOnHover"), workspace: () => isl.s("srcDesk"),
        battery: () => fl.islandRestBattery, smart: () => fl.islandRestSmartBattery, red: () => fl.islandRestTimerUrgent,
        sounds: () => Rosa.Prefs.sfxEnabled,
        // these two are kept by the shelf's helper, a moment later
        icons: () => (Shelf.ActivityIconPolicy.preferences || {}).iconPolicySmart !== false, swipe: () => Shelf.ShelfNavigation.gestures })
    property bool was: false
    property bool half: false
    // one press at the switch itself, one on the words: each flips it once
    function tryTab(tab) { return [[20, () => { press("tab-" + tab) }], [60, () => { is("tab", tabs().tab, tab) }], ["tab-" + tab]].concat(...B.tabs("quickintosh", ["barTime"]).filter(t => t.id === tab)[0].sections.map(s => [].concat(...s.rows.map(r =>
        r.kind === "switch" ? [
            [20, () => { was = real[r.id](); if (get("row-" + r.id).checked !== was) bad.push(r.id + " does not show its setting"); press("row-" + r.id, 30) }],
            [() => real[r.id]() !== was, () => { if (real[r.id]() === was) bad.push(r.id + " did not change its setting"); if (get("row-" + r.id).checked === was) bad.push(r.id + " does not show the change"); press("row-" + r.id) }],
            [() => real[r.id]() === was, () => { if (real[r.id]() !== was) bad.push(r.id + " did not change back") }] ]
        : r.kind === "link" ? [
            [20, () => press("row-" + r.id)],
            [80, () => { is(r.id + " opens", win.route, r.page); if (r.page !== "weather") { var l = get("subPage"); if (!l || !l.item || l.item.implicitHeight < 60) bad.push(r.page + " is empty") } }], ["page-" + r.page],
            [10, () => win.back()], [60, () => { is("Back from " + r.page, where(), "bar-island/" + tab) }] ]
        : [])))) }
    // opens a page, presses some of its things and says what must be set then
    function atTop() { for (var v = get("subPage"); v; v = v.parent) if (v.contentY !== undefined) { is(win.route + " starts at", v.contentY, 0); return } }
    function onPage(page, ...what) { return [[20, () => win.navigate(page)], [60, atTop]].concat(...what.map(w => [[60, () => press(w[0], w[3])], [60, () => is(page + " " + w[0], w[1](), w[2])]])) }
    function pick(name) { return () => press(name) }
    readonly property var script: F.scripts(fl ? fl.islandFaceScripts : {})
    property var kept: null

    property var steps: [].concat([
        [() => win.initialized && has("barIslandTabs"), () => { fl = tabs().flags; is("opens at", where(), "bar-island/bar"); is("tabs", tabs().all.map(t => t.name), ["Bar", "Date and time", "Island", "Pop-ups and calls", "Advanced"])
            is("title", win.page.title, "Bar & Island"); is("first in the list", list.sidebar[0].id, "bar-island"); if (list.page("menubar") || list.page("island")) bad.push("an old page is still listed")
            var last = get("tab-advanced"), strip = get("tabs"); if (last.mapToItem(strip, 0, 0).x + last.width > strip.width) bad.push("the tabs do not fit") }]],
        tryTab("bar"), tryTab("time"), tryTab("island"), tryTab("popups"), tryTab("advanced"), [
        // showing the island again also lets it open (an old switch without a button)
        [20, () => { press("tab-island") }], [60, () => { isl.setStyle("dashboardEnabled", false); press("row-show") }], [60, () => press("row-show")], [60, () => { is("the island can open again", isl.s("dashboardEnabled"), true)
            press("tab-advanced"); isl.setStyle("sfx", false); Rosa.Prefs.set("sfxEnabled", false) }], [60, () => press("row-sounds")], [60, () => { is("sounds on", [Rosa.Prefs.sfxEnabled, isl.s("sfx")], [true, true]); press("row-sounds"); win.navigate("bar-island") }],
        [60, () => { is("sounds off", Rosa.Prefs.sfxEnabled, false); is("the page's own name keeps the tab", where(), "bar-island/advanced") }],
        // the keyboard goes along the tabs and flips a switch
        [20, () => { press("tab-bar"); get("tab-bar").forceActiveFocus(); tc.keyClick(Qt.Key_Right) }], [60, () => { is("right key", tabs().tab, "time"); was = opt.topbar.clockVisible; get("row-clock").forceActiveFocus(); tc.keyClick(Qt.Key_Space) }],
        [40, () => { if (opt.topbar.clockVisible === was) bad.push("Space does not flip a switch"); tc.keyClick(Qt.Key_Space) }]],
        // ── the bar's pages ──
        onPage("bar-controls", ["button-bluetooth", () => fl.barControlsOff, ["bluetooth"]], ["button-quiet", () => fl.barControlsOff, ["bluetooth", "quiet"]], ["button-bluetooth", () => fl.barControlsOff, ["quiet"]], ["button-quiet", () => fl.barControlsOff, []]),
        onPage("bar-colours", ["pick-dark", () => opt.topbar.foregroundMode, "dark"], ["pick-custom", () => opt.topbar.foregroundMode, "custom"]), [
        [80, () => { get("ownColour").picked("#ff9f0a"); is("own colour", String(opt.topbar.foregroundColor), "#ff9f0a") }], ["own-colour"], [20, () => press("pick-auto")], [60, () => { is("follows the wallpaper", opt.topbar.foregroundMode, "auto"); is("the colour field with another pick", has("ownColour"), false) }]],
        onPage("bar-datetime", ...C.DESIGNS.map(d => ["barDesign-" + d.key, () => fl.barClock, d.key])), [
        [20, () => { fl.barClock = "plain"; win.navigate("bar-island"); press("tab-time") }], [80, () => { is("rows without a pill", rowsOf("time").map(r => r.id), ["date", "clock", "where", "design", "font"]); is("design", get("row-design").value, "No pill") }]],
        onPage("bar-font", ...C.FONTS.map(f => ["barFont-" + f.key, () => fl.barClockFont, f.key])),
        onPage("bar-where", ["pick-island", () => [fl.islandTime, fl.islandShowsTime, fl.islandRestClock], [true, true, "day"]]), [
        [20, () => { win.back(); win.navigate("bar-island") }], [80, () => { is("rows with the time on the island", rowsOf("time").map(r => r.id), ["where", "clockDesign"]); is("where", get("row-where").value, "Island"); fl.islandTime = false; fl.barClock = "flip" }],
        [60, () => is("rows with a pill", rowsOf("time").map(r => r.id), ["date", "clock", "where", "design"])]],
        // ── the island's pages ──
        onPage("island-shape", ["shape-notch", () => isl.s("surfaceMode"), "notch"], ["shape-island", () => isl.s("surfaceMode"), "island"]), [
        // the pictures move, but not while the window is behind; other screens only when there are some
        [20, () => { kept = item().t; is("other screens with one", has("otherScreens"), false) }], [200, () => { if (item().t === kept) bad.push("the shapes do not move"); item().screens = 2; item().front = false; kept = item().t }],
        [200, () => { if (item().t !== kept) bad.push("the shapes move behind other windows"); press("choice-notch") }], [60, () => { is("other screens", isl.s("externalSurfaceMode"), "notch"); win.navigate("bar-island"); press("tab-island") }],
        [60, () => { is("other screens with one", has("row-screens"), false); tabs().screens = 2 }], [60, () => { is("other screens", get("row-screens").value, "Notch") }]],
        onPage("island-resting", ["pick-glow", () => isl.s("interactionPreset"), "classic"], ["pick-clean", () => isl.s("interactionPreset"), "droppy"]),
        onPage("island-material", ["pick-solid", () => fl.islandMaterial, "solid"], ["pick-black", () => isl.s("shelfMaterial"), "black"], ["pick-glass", () => isl.s("shelfMaterial"), "black"], ["pick-dynamic", () => fl.islandMaterial, "dynamic"]),
        onPage("island-size", ["sliderTrack", () => isl.s("shelfWidth") > 900 && isl.s("shelfWidth") < 1100 && isl.s("shelfWidth") % 20, 0]), [
        [20, () => { var h = get("openHeight"); h.moved(h.snap(9999)); is("never higher than the island can be", isl.s("shelfHeight"), 520) }]],
        onPage("island-animations", ["motion-minimal", () => P.motion(k => isl.s(k)), "minimal"], ["motion-calm", () => P.motion(k => isl.s(k)), "calm"], ["motion-full", () => P.motion(k => isl.s(k)), "full"]), [
        [20, () => isl.setStyle("sparks", !isl.s("sparks"))], [60, () => { get("ownMix"); item().front = false; is("the pictures behind other windows", item().playing, false); item().front = true; is("the pictures in front", item().playing, true); win.navigate("bar-island") }], [60, () => { is("a mix by hand", get("row-animations").value, "Your own mix"); isl.setStyle("sparks", !isl.s("sparks")) }]],
        onPage("island-popups", ["choice-long", () => P.stay(isl.s("dwellMs")), "long"]), [].concat(...P.events().map(e => [
            [20, () => { was = get("event-" + e.id).checked; press("event-" + e.id) }], [40, () => { is(e.name, [get("event-" + e.id).checked, P.eventOn(e, k => isl.s(k), k => Rosa.Prefs[k])], [!was, !was]); is("the strip shows it", get("popupWords").text, was ? e.name + " is off" : e.say); var t = get("event-" + e.id); if (t.width < 130 || t.x + t.width > t.parent.width + 1) bad.push("does not fit: " + e.name) }]])), [
        [20, () => { kept = get("popupWords").text; item().front = false; is("the strip behind other windows", item().playing, false) }], [20, () => { item().front = true; is("the strip in front", item().playing, true) }], [() => get("popupWords").text !== kept, () => { if (get("popupWords").text === kept) bad.push("the strip does not go round") }]],
        onPage("island-calls", ["call-wave", () => isl.s("voiceClassic"), false], ["call-classic", () => isl.s("voiceClassic"), true], ["choice-minimized", () => isl.s("voiceLayout"), "minimized"], ["row-Incoming calls", () => [isl.s("srcCall"), isl.s("voiceIncoming")], [false, false]],
            ["row-Call time", () => isl.s("voiceDuration"), false], ["row-Call buttons", () => isl.s("voiceControls"), false], ["row-Privacy dot", () => isl.s("privacy"), false], ["row-Privacy dot", () => isl.s("privacy"), true]),
        onPage("island-position", ["choice-left", () => isl.s("align"), "left"], ["choice-center", () => isl.s("align"), "center"]), [
        [20, () => { is("which screen with one", has("whichScreen"), false); item().screens = 2 }], [60, () => { get("whichScreen"); is("as tall as the bar's button", get("closedHeight").value, 36)
            for (var k of [["shift", "offsetX", 40], ["closedHeight", "pillHeight", 30], ["closedWidth", "pillMin", 120]]) { get(k[0]).moved(k[2]); is(k[1], isl.s(k[1]), k[2]) } }]],
        // ── cards: a switch keeps the card's place, an arrow moves it and flips nothing ──
        [[20, () => { win.navigate("island-cards"); kept = W.normalize(fl.islandWidgets); root.first = kept[0]; root.second = kept[1] }]],
        [
        [60, () => press("widget-" + first, 30)], [60, () => { is("card off", fl.islandWidgets, kept.slice(1)); is("no arrows on it", has("down-" + first), false); press("widget-" + first) }],
        [60, () => { is("card on again, at its place", fl.islandWidgets, kept); is("the first cannot go up", get("up-" + first).enabled, false); press("down-" + first) }],
        [260, () => { is("moved down", fl.islandWidgets, [second, first].concat(kept.slice(2))); if (get("widget-" + first).y !== 62) bad.push("the row did not move"); press("up-" + first) }],
        [260, () => { is("moved up", fl.islandWidgets, kept); fl.islandWidgets = [second, first] }], [260, () => { if (get("widget-" + second).y !== 0) bad.push("a change made on the island does not show"); fl.islandWidgets = [] }]],
        [].concat(...P.CARDS.map(c => [[40, () => press("card-" + c.flag)], [40, () => { is(c.name, fl[c.flag], false); press("card-" + c.flag) }], [40, () => is(c.name, fl[c.flag], true)]])), [
        // ── the face ──
        [20, () => win.navigate("island-face")], [200, () => { atTop(); item().front = false; is("the face behind other windows", get("bigFace").moving, false); item().front = true; is("the face in front", get("bigFace").moving, true); is("steps", script.nothing.steps.length > 0, true); is("the big face", get("bigFace").mood, script[F.EVENTS[0][0]].steps[0][0]); press("event-timer") }],
        [60, () => { is("first step chosen", get("step-0").on, true); is("the big face", get("bigFace").mood, script.timer.steps[0][0]); press("face-star") }],
        [60, () => { is("expression", script.timer.steps[0][0], "star"); is("the big face", get("bigFace").mood, "star"); kept = script.timer.steps[0][1]; press("more") }],
        [60, () => { is("longer", script.timer.steps[0][1], kept + 1); is("says", get("secs").text, (kept + 1) + " s"); press("less") }], [60, () => { is("shorter", script.timer.steps[0][1], kept); kept = script.timer.steps.length; press("add") }],
        ["face"], [60, () => { is("a step more", script.timer.steps.length, kept + 1); is("the new one is chosen", get("step-" + kept).on, true); press("remove") }],
        [60, () => { is("a step less", script.timer.steps.length, kept); is("the one before is chosen", get("step-" + (kept - 1)).on, true); was = script.timer.loop; press("repeat") }],
        [60, () => { is("repeat", script.timer.loop, !was); press("repeat"); fl.islandFaceScripts = { timer: { steps: [["cry", 1], ["love", 1]], loop: false } } }],
        [60, () => { press("step-1") }], [60, () => { is("a press on a step", get("bigFace").mood, "love"); press("play") }], [60, () => { is("plays from the start", get("bigFace").mood, "cry"); is("key", get("play").label, "Stop") }],
        [() => get("bigFace").mood === "love", () => is("goes on", get("bigFace").mood, "love")], [() => get("play").label === "Play", () => { is("ends", get("play").label, "Play"); press("remove") }],
        [60, () => { is("one left", script.timer.steps.length, 1); is("the last one stays", get("remove").enabled, false); is("it cannot be shorter", get("less").enabled, false); press("event-nothing") }],
        [60, () => { is("another event", get("bigFace").mood, script.nothing.steps[0][0]); is("only what was changed is kept", Object.keys(fl.islandFaceScripts), ["timer"]) }],
        // ── the search, and the old pages' names ──
        [20, () => { is("search", list.search("capsule").some(r => r.id === "island-shape"), true); is("search in every tab", list.search("swipe between").map(r => r.id), ["bar-island", "bar-island"]); win.choose({ id: "bar-island", term: "Swipe between pages" }) }],
        [160, () => { is("a found row's tab", where(), "bar-island/advanced"); is("it is marked", get("row-swipe").activeFocus, true); win.navigate("menubar") }], [60, () => { is("Menu Bar", where(), "bar-island/bar"); win.navigate("RosaPage") }],
        [60, () => { is("Dynamic Island", where(), "bar-island/island"); win.navigate("weather") }], [60, () => win.back()], [60, () => { is("the tab that was open", where(), "bar-island/island"); isl.setStyle("shelfWidth", 900); press("tab-advanced") }],
        // ── reset asks first ──
        [60, () => press("row-reset")], [60, () => { is("asks", get("row-reset").value, "Press again"); is("not yet", isl.s("shelfWidth"), 900) }], ["reset"], [20, () => press("row-reset")], [60, () => { is("reset", isl.s("shelfWidth") !== 900, true); is("done asking", get("row-reset").value, "") }],
        [20, () => press("row-reset")], [4300, () => { is("forgets after a while", get("row-reset").value, "") }]],
        // ── the other desktop styles ──
        onPage("desktop-style", ["pick-island", () => fl.barStyle, "island"]), [
        [() => !list.page("bar-controls"), () => { is("stays on the page", win.route, "desktop-style"); is("no bar pages", ["bar-controls", "bar-datetime", "island-face"].filter(id => list.page(id)), []); win.navigate("bar-island") }],
        [80, () => { is("tabs of the island style", tabs().all.map(t => t.id), ["island", "popups", "advanced"]); press("tab-island") }], ["island-style"], [20, () => { is("material", get("row-materialAlone").value, "Follows wallpaper"); win.navigate("desktop-style") }], [60, () => press("pick-pill")],
        [60, () => { is("pill", fl.barStyle, "pill"); win.navigate("bar-island") }], [80, () => { is("rows of the Pill", rowsOf("advanced").map(r => r.id), ["styleOfPill"]); is("no tabs for one", has("tabs"), false) }], ["pill-style"],
        [20, () => { fl.barStyle = "quickintosh" }], [() => !!list.page("bar-controls"), () => {}], [60, () => { press("tab-island") }], ["wide"],
        // two cards side by side when there is room
        [60, () => { tabs().parent.width = 720 }], [80, () => { var g = get("sections"), cards = Array.from(g.children).filter(c => c.visible && c.title); is("two columns", [g.columns, cards.length, cards[0].y === cards[1].y, cards[0].width === cards[1].width], [2, 2, true, true]) }]])
    property string first: ""
    property string second: ""
    property int step: 0
    property int waited: 0
    Timer { id: run; interval: 700; running: true; onTriggered: {
        var now = root.steps[root.step];
        if (typeof now[0] === "function" && !now[0]() && root.waited < 4000) { root.waited += 30; run.interval = 30; run.start(); return }
        root.waited = 0;
        try { if (typeof now[0] === "string") root.snap(now[0]); else now[1]() } catch (e) { root.bad.push("step " + root.step + ": " + e) }
        root.step++;
        if (root.step < root.steps.length && root.bad.length < 9) {
            var wait = root.steps[root.step][0], shots = !!Quickshell.env("SHOT");
            run.interval = typeof now[0] === "string" ? (shots ? 60 : 1) : typeof wait === "string" ? (shots ? 350 : 1) : typeof wait === "function" ? 30 : wait; run.start() }
        else { end.start() }
    } }
    Timer { id: end; interval: 200; onTriggered: { console.log("RESULT " + (root.bad.length ? "bad " + root.bad.join(" ;; ") : "ok")); Qt.quit() } }
}
QML
out="$(HOME="$tmp/home" XDG_CACHE_HOME="$tmp/home/.cache" XDG_STATE_HOME="$tmp/state" XDG_CONFIG_HOME="$tmp/home/.config" SHOT="${SHOT:-}" \
    QML_IMPORT_PATH="$plugin" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 75 quickshell -p "$tmp/q/shell.qml" 2>&1)"
problems="$(printf '%s\n' "$out" | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "look/|settingspages|settingsapp|SettingsCatalog|notchface|barclock" | grep -E "is not a type|ReferenceError|TypeError|Cannot|Unable|unavailable|Binding loop|Error:|non-existent" | sort -u | head -12)"
# rosa's always-on workspace dots stay off the island (it has a pop-up instead)
grep -q workspaceIndicators "$qs_root/qi/rosa/overlays/IslandWindow.qml" && problems="$problems the workspace dots are back on the island"
printf '%s\n' "$out" | grep -q "RESULT ok" && [ -z "$problems" ] && { echo "barisland: ok"; exit 0; }
printf '%s\n' "$out" | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-3000; printf '%s\n' "$problems"
echo "barisland: FAILED"; exit 1
