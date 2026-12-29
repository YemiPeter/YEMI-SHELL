#!/usr/bin/env bash
# Settings → Menu Bar (owner, 2026-12-28; docs/BAR.md) in the real Settings window, off-screen, with real presses in a
# throwaway home:
#  - the sidebar: "Bar & Island" is a section of two pages, Dynamic Island and Menu Bar; the title is no page and hides
#    while searching; the window opens on the island;
#  - every switch on the page changes its own setting, once per press, and back;
#  - every row with an arrow opens its page, says what is picked, and Back returns to the page it came from;
#  - the pages behind the rows: date and clock, designs, fonts, colours, the buttons of the controls;
#  - the battery's messages are behind a row of the island's page; the bot's own page: what happens, steps, seconds, play, repeat, expressions;
#  - the search finds the rows, and the other desktop styles have no Menu Bar, no Face and no section title.
# SHOT=<dir> saves pictures (with the colours of your wallpaper, read only).
#   bash quickshell/tests/qml/barpage.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"   # before HOME is a throwaway
colours="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell/colors.json"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/q" "$tmp/home/.cache/yemi-shell" "$tmp/state/quickshell"
cp -a "$qs_root/." "$tmp/q/"
[ -n "${SHOT:-}" ] && [ -f "$colours" ] && cp "$colours" "$tmp/home/.cache/yemi-shell/"
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"
# the Settings app's own file with the test in place of its window: Quickshell must see its list of modules
sed '/^ShellRoot {/,$d' "$qs_root/qi-settings.qml" > "$tmp/q/shell.qml"
cat >> "$tmp/q/shell.qml" <<'QML'
import QtQuick
import QtTest
import qs.qi.services as Svc
import "qi/yemi/notchface/faces.js" as F
import "qi/yemi/barclock/barclock.js" as C
import "qi/yemi/barpanel/barpanel.js" as Panel
ShellRoot {
    id: root
    property var bad: []
    property var fl: null                     // the settings (Flags) as the page has them: its file is loaded by path and has its own
    readonly property var opt: Svc.ShellConfig.options
    readonly property var list: Svc.SettingsCatalog
    QiSettings.SettingsWindow { id: win; implicitWidth: 760; implicitHeight: 680; TestCase { id: tc; when: false } }

    function find(item, name) { if (!item || !item.visible) return null; if (item.objectName === name) return item; for (var c of item.children || []) { var x = find(c, name); if (x) return x } return null }
    function has(name) { return !!find(win.contentItem, name) }
    function get(name) { var i = find(win.contentItem, name); if (!i) bad.push("nothing called " + name + " on " + win.route); return i }
    function text(item, words) { if (!item || !item.visible) return null; if (item.text === words) return item; for (var c of item.children || []) { var x = text(c, words); if (x) return x } return null }
    function value(name) { return find(get(name), "linkValue").text }
    // a real press, after scrolling to it
    function press(name) { var i = get(name); if (!i) return
        if (i.checked !== undefined && i.label) i = find(i, "switch-" + i.label) || i      // a switch is pressed at the switch
        for (var v = i.parent; v; v = v.parent) if (v.contentY !== undefined && v.contentHeight > v.height) { v.contentY = Math.max(0, Math.min(v.contentHeight - v.height, i.mapToItem(v.contentItem, 0, 0).y - v.height / 2 + i.height / 2)); break }
        tc.mouseClick(i, i.width / 2, i.height / 2) }
    function is(who, got, want) { if (JSON.stringify(got) !== JSON.stringify(want)) bad.push(who + ": " + JSON.stringify(got) + ", not " + JSON.stringify(want)) }
    function snap(n) { var s = Quickshell.env("SHOT"); if (s) for (var c of win.contentItem.children) if (c.radius === 18) c.grabToImage(r => r.saveToFile(s + "/" + n + ".png")) }
    // a press on one of the desktop style tiles, by the word on it
    function style(word) { var t = text(get("yemiBarStyle"), word); if (t) tc.mouseClick(t); else bad.push("no style tile " + word) }
    function sidebar() { return list.sidebar.filter(r => r.group === 0).map(r => r.title) }

    property bool was: false
    function flips(name, real) { return [
        [20, () => { was = real(); if (get(name).checked !== was) bad.push(name + " does not show its setting"); press(name) }],
        [() => real() !== was, () => { if (real() === was) bad.push(name + " did not change its setting"); if (get(name).checked === was) bad.push(name + " does not show the change"); press(name) }],
        [() => real() === was, () => { if (real() !== was) bad.push(name + " did not change back") }]] }
    function opens(name, page, from) { return [
        [20, () => press(name)], [80, () => { is(name + " opens", win.route, page); var l = win.page; if (!l || l.id !== page) bad.push(page + " is not in the list") }], ["page-" + page],
        [10, () => win.back()], [60, () => is("Back from " + page, win.route, from)]] }
    function picks(...what) { return [].concat(...what.map(w => [[60, () => press(w[0])], [60, () => is(win.route + " " + w[0], w[1](), w[2])]])) }
    readonly property var script: F.scripts(fl ? fl.islandFaceScripts : {})
    property var kept: null

    property var steps: [].concat([
        [() => win.initialized && has("batteryLink"), () => { is("opens at", win.route, "island"); is("the section", sidebar(), ["Dynamic Island", "Bot", "Menu Bar"]); is("first in the list", list.sidebar[0].id, "island")
            is("its title", get("firstSection").text, "Bar & Island"); is("the page that held both", list.page("bar-island"), null)
            var t = get("firstSection"), first = text(win.contentItem, "Dynamic Island"); if (t.mapToItem(null, 0, 0).y + t.height > first.mapToItem(null, 0, 0).y + 2) bad.push("the title is not above the section")
            tc.mouseClick(t) }],
        [40, () => { is("a press on the title", win.route, "island"); tc.mouseClick(text(win.contentItem, "Menu Bar")) }],
        [() => has("barControls"), () => { is("a press on Menu Bar", win.route, "menubar"); for (var v = get("barControls"); v; v = v.parent) if (v.flags) { fl = v.flags; break } }], ["menubar"]],
        // ── the page ──
        flips("barAppIcons", () => fl.barAppIcons), flips("barAppName", () => fl.barAppName),
        flips("barControls", () => fl.barControls), flips("barPercent", () => fl.barBatteryPercent), flips("barBackground", () => fl.barBackground), flips("barAnimated", () => fl.barControlsAnimated),
        flips("barHides", () => opt.menuBar.hideMode === "always" && opt.menuBar.autoHide),
        opens("barDateTime", "bar-datetime", "menubar"), opens("barColours", "bar-colours", "menubar"), opens("barButtons", "bar-controls", "menubar"), [
        [20, () => { is("what the rows say", [value("barDateTime"), value("barColours"), value("barButtons")], [C.label(fl.barClock), "Wallpaper", "All"])
            // rows of one card are as tall as each other
            is("row heights", ["barControls", "barDateTime", "barBackground", "barColours", "barButtons"].map(n => get(n).height), [56, 56, 56, 56, 56]); win.navigate("bar-controls") }]],
        // ── the pages behind its rows ──
        [].concat(...Panel.BUTTONS.map(b => flips("button-" + b.key, () => !Panel.has(fl.barControlsOff, b.key)))),
        picks(["button-bluetooth", () => fl.barControlsOff, ["bluetooth"]], ["button-quiet", () => fl.barControlsOff, ["bluetooth", "quiet"]]), [
        [20, () => win.navigate("menubar")], [80, () => { is("buttons", value("barButtons"), "5 of 7"); fl.barControlsOff = []; win.navigate("bar-colours") }], [60, () => is("no colour field", has("ownColour"), false)]],
        picks(["colour-light", () => opt.topbar.foregroundMode, "light"], ["colour-dark", () => opt.topbar.foregroundMode, "dark"], ["colour-custom", () => opt.topbar.foregroundMode, "custom"]), [
        [60, () => { is("the one in use", ["auto", "light", "dark", "custom"].map(k => get("colour-" + k).checked), [false, false, false, true]); get("ownColour").picked("#ff9f0a"); is("own colour", String(opt.topbar.foregroundColor), "#ff9f0a") }], ["own-colour"],
        [20, () => win.navigate("menubar")], [80, () => { is("colours", value("barColours"), "Your own"); win.navigate("bar-colours") }], [60, () => press("colour-auto")], [60, () => { is("follows the wallpaper", opt.topbar.foregroundMode, "auto"); win.navigate("menubar") }],
        // the same with the keyboard
        [80, () => { get("barColours").forceActiveFocus(); tc.keyClick(Qt.Key_Return) }], [80, () => { is("Return on a row", win.route, "bar-colours"); get("colour-light").forceActiveFocus(); tc.keyClick(Qt.Key_Space) }],
        [60, () => { is("Space on a choice", opt.topbar.foregroundMode, "light"); opt.topbar.foregroundMode = "auto"; win.navigate("bar-datetime") }], [60, () => {}]],
        flips("barDate", () => opt.topbar.clockTextVisible), flips("barTime", () => opt.topbar.clockVisible),
        picks(...C.DESIGNS.map(d => ["barDesign-" + d.key, () => [fl.barClock, get("barDesign-" + d.key).on, has("barFonts")], [d.key, true, d.key === "plain"]])),
        [[20, () => { fl.barClock = "plain" }]], picks(...C.FONTS.map(f => ["barFont-" + f.key, () => fl.barClockFont, f.key])), [
        [20, () => { is("no note", has("onIslandNote"), false); fl.islandRestClock = "day"; fl.islandTime = true }], [60, () => { get("onIslandNote"); win.navigate("menubar") }],
        [80, () => { is("the time is on the island", value("barDateTime"), "On the island"); fl.islandTime = false }], [60, () => { is("and back", value("barDateTime"), "No pill"); win.navigate("island") }]],
        // ── the battery's messages, behind a row of the island's page ──
        [[80, () => is("the levels", value("batteryLink"), "50%, 20%, 10%, 5%")]], opens("batteryLink", "island-battery", "island"), [[20, () => win.navigate("island-battery")], [60, () => {}]],
        flips("onPlug", () => fl.batteryOnPlug), flips("onUnplug", () => fl.batteryOnUnplug), flips("onFull", () => fl.batteryOnFull),
        picks(["level-50", () => fl.batteryLevels, [20, 10, 5]], ["level-80", () => fl.batteryLevels, [80, 20, 10, 5]], ["level-5", () => fl.batteryLevels, [80, 20, 10, 5]]), [
        [20, () => { press("level-30") }], [1700, () => { is("the sample", [get("sampleFlip").say.title, get("sampleFlip").say.value, get("sampleIsland").height > 70], ["30% Battery", "30%", true]) }], ["battery"],
        [() => get("sampleIsland").height <= 36, () => { is("the sample closes", get("sampleIsland").width, 196); fl.batteryLevels = [50, 20, 10, 5]; win.navigate("island") }],
        // ── the bot: a page of its own in the sidebar ──
        [80, () => { is("no row for the face on the island's page", has("faceLink"), false); tc.mouseClick(text(win.contentItem, "Bot")) }], [80, () => is("a press on Bot", win.route, "bot")]],
        flips("botShown", () => fl.islandBot), [
        [200, () => { var p = get("faceScripts"); p.front = false; is("the face behind other windows", get("bigFace").moving, false); p.front = true; is("the face in front", get("bigFace").moving, true); is("steps", script.nothing.steps.length > 0, true); is("the big face", get("bigFace").mood, script[F.EVENTS[0][0]].steps[0][0]); press("event-timer") }],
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
        // ── the search ──
        [20, () => { is("search", [["open apps", "menubar"], ["animated buttons", "menubar"], ["flip tiles", "bar-datetime"], ["your own colour", "bar-colours"], ["bot on the island", "bot"], ["capsule", "island"]].map(s => list.search(s[0]).some(r => r.id === s[1])), [true, true, true, true, true, true])
            win.choose({ id: "menubar", term: "Animated buttons" }) }],
        [260, () => { is("a found row's page", win.route, "menubar"); is("it is marked", get("barAnimated").activeFocus, true); var s = text(win.contentItem, "Bar & Island").parent; while (s && s.query === undefined) s = s.parent; kept = s; if (s) s.query = "wifi" }],
        [60, () => { is("the title while searching", has("firstSection"), false); if (kept) kept.query = "" }],
        // ── the other desktop styles have no bar ──
        [20, () => { fl.barStyle = "island" }], [() => !list.page("menubar"), () => { is("no bar pages", ["menubar", "bar-controls", "bar-datetime", "bar-colours", "bot"].filter(id => list.page(id)), []); is("the section alone", [sidebar(), list.firstSection], [["Dynamic Island"], ""]); win.navigate("island") }],
        [80, () => { is("the island's page there", win.route, "island"); is("the battery there too", has("batteryLink"), true); is("no title", has("firstSection"), false) }], ["island-style"],
        // the tiles themselves, pressed: each saves the name the shell knows (Mac once saved "yemi-shell", and the pill came up)
        [60, () => style("Pill")], [60, () => { is("the Pill tile", fl.barStyle, "pill"); style("Dynamic Island") }], [60, () => { is("the Dynamic Island tile", fl.barStyle, "island"); style("Mac") }],
        [60, () => { is("the Mac tile", fl.barStyle, "mac"); is("the Mac tile is lit", get("yemiBarStyle").current, "mac") }],
        [() => !!list.page("menubar"), () => is("and back", sidebar(), ["Dynamic Island", "Bot", "Menu Bar"])]])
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
printf '%s\n' "$out" | grep -q "RESULT ok" && [ -z "$problems" ] && { echo "barpage: ok"; exit 0; }
printf '%s\n' "$out" | sed -E 's/\x1b\[[0-9;]*m//g' | grep -E "RESULT|caused by|is not a type|ERROR" | tail -8 | cut -c1-3000; printf '%s\n' "$problems"
echo "barpage: FAILED"; exit 1
