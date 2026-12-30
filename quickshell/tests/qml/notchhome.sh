#!/usr/bin/env bash
# Rosa's NotchBar-style Home (qi/yemi/notchhome/NotchHome.qml; docs/ISLAND-DASHBOARD.md): it loads, and
# step 1's top row is there: the Home tab (selected, with its name), the reveal arrow and an empty body;
# step 2's smart reveal works: Settings and Stats hide at rest, come out one by one (nearest the arrow
# first) when the cursor is near, tuck back in when it leaves, a click on the arrow pins them out, and
# closing the dashboard resets it; step 3's left column: now playing (placeholder, then a fake player's
# title and artist, play/pause reaching it) and the month calendar (this month, today circled, a dot under
# an event day, month arrows, back to this month on close); step 4's middle column: weather (none, then a
# fake: temperature, condition, place and high/low, picture) and Up Next (nothing, then a meeting in 4
# minutes with a Join button and a later event without one); step 5's timer: chips at rest, a running
# countdown with Pause, Resume when paused, "Time's up" with Dismiss, chips again after; the Claude usage
# ring (no data, then the reference's 58% / 2h 24m left / weekly 31% from a saved file); step 6's Stats card
# (the Stats button swaps it in, CPU and memory, the monitor watched only while it shows, closing the
# dashboard returns to Home and resets the reveal; the left pill names the card shown; the tapped
# Stats button turns into Home, stays out, and takes the island back). (The battery pill only shows on a machine with a battery.) Also checks that
# rosa's dashboard is patched to use it.
#   bash quickshell/tests/qml/notchhome.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/qi/yemi/notchhome" "$tmp/qi/yemi/notchhome"
cp -r "$qs_root/qi/yemi/notchstats" "$tmp/qi/yemi/notchstats"
# the battery pill is the owner's pill-bar battery (notchpower/NotchBattery.qml)
mkdir -p "$tmp/qi/yemi/notchpower"; cp "$qs_root/qi/yemi/notchpower/NotchBattery.qml" "$qs_root/qi/yemi/notchpower/notchpower.js" "$tmp/qi/yemi/notchpower/"
# Home's lifted cards (the island's one design)
cp -r "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/notchwidgets"
# the island's shared style (colours, corners, spacing, text sizes)
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
# Fakes of the shell services the left column reads (Players, the pill's Events).
cp -r "$here/fakes/." "$tmp/" 2>/dev/null || true
# The island lays out repeating events with the shell's own services/repeats.js.
cp "$qs_root/services/repeats.js" "$tmp/services/"

# A sample of what scripts/claude-usage-statusline.sh saves (the reference's numbers).
now="$(date +%s)"
printf '{"rate_limits":{"five_hour":{"used_percentage":57.6,"resets_at":%s},"seven_day":{"used_percentage":31.2,"resets_at":%s}},"saved_at":%s}' \
    "$((now + 2*3600 + 24*60 + 30))" "$((now + 3*86400))" "$now" > "$tmp/claude-usage.json"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/notchhome"
import "services" as FakeSvc
import "modules/pill/Singletons" as FakePill
import "singletons" as FakeS
ShellRoot {
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 368
        NotchHome { id: home; anchors.fill: parent }
    }
    function schedOf(home) { return find(home, "notchCalendarBody").schedule; }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        if (!item) return out;
        if (typeof item.text === "string") out.push(item.text);
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    property var bad: []
    readonly property var months: ["January","February","March","April","May","June","July","August","September","October","November","December"]
    // Fake of YEMI SHELL's ResourcesState over the shell's SystemUsage.
    QtObject {
        id: fakeResources
        property int watchers: 0
        function watch(on) { watchers = Math.max(0, watchers + (on ? 1 : -1)) }
        property QtObject usage: QtObject {
            property real cpuPerc: 0.12
            property real cpuTemp: 54
            property var cpuUsageHistory: [0.1, 0.3, 0.2, 0.12]
            property real memUsed: 4.9 * 1073741824
            property real memTotal: 15.2 * 1073741824
            readonly property real memPerc: memUsed / memTotal
        }
    }
    // Fake of rosa's Timers: the calls NotchHome makes.
    QtObject {
        id: fakeTimers
        property var items: []
        property double now: 0
        readonly property var soonest: items.length ? items[0] : null
        function start(sec, label) { items = [{ id: 1, label: label, total: sec, left: sec, running: true, ringing: false }] }
        function left(t) { return t ? t.left : 0 }
        function progress(t) { return t ? t.left / t.total : 0 }
        function toggle(id) { var t = Object.assign({}, items[0]); t.running = !t.running; items = [t] }
        function ring() { var t = Object.assign({}, items[0]); t.running = false; t.ringing = true; items = [t] }
        function cancel(id) { items = [] }
        function dismiss(id) { items = [] }
    }
    QtObject {
        id: fakeWeather
        property bool available: true
        property real tempC: 26.6
        property string description: "Partly Cloudy"
        property int weatherCode: 2
        property bool isDay: true
        property string city: "Cupertino"
        property var forecast: [{ tempMax: 31, tempMin: 22 }]
    }
    QtObject {
        id: fakePlayer
        property string trackTitle: "Midnight City"
        property var trackArtist: "M83"
        property string trackArtUrl: ""
        property bool isPlaying: false
        property string identity: "Fake"
        function togglePlaying() { isPlaying = !isPlaying }
        function previous() {}
        function next() {}
    }
    property int phase: 0
    function slotShown(n) { var x = find(home, n + "Slot"); return !!x && x.shown === true; }
    Timer {
        id: step; interval: 900; running: true; repeat: true
        onTriggered: {
            if (phase === 0) {
                ["notchTabs", "notchTab", "notchChecks", "notchBattery", "notchSettings", "notchStats", "notchReveal",
                 "notchNearZone", "notchBody"].forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (find(home, "notchTabName").text !== "Home") bad.push("left pill does not say Home");
                // the battery pill: the pill bar's battery, no liquid pill at start-up
                if (home.hasBattery && !find(home, "notchHomeBattery")) bad.push("battery pill is not the pill-bar battery");
                if (home.battJustPlugged) bad.push("liquid pill shows at start-up");
                if (home.activeTab !== "home") bad.push("Home is not selected");
                if (!find(home, "notchBody")) bad.push("no body");
                // At rest: Settings and Stats tucked behind the arrow.
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("hidden buttons show at rest");
                // Cursor near: they come out, Settings (nearest the arrow) first.
                home.near = true;
                phase = 1; step.interval = 55;
            } else if (phase === 1) {
                // ~60 ms in: Settings out, Stats not yet (one by one).
                if (!(slotShown("notchSettings") && !slotShown("notchStats"))) bad.push("not one by one: settings=" + slotShown("notchSettings") + " stats=" + slotShown("notchStats") + " level=" + home.revealLevel);
                phase = 2; step.interval = 600;
            } else if (phase === 2) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("not all out when near");
                ["notchWifi", "notchBluetooth", "notchSound", "notchDnd", "notchLock", "notchPower"].forEach(function (n) {
                    if (!slotShown(n)) bad.push(n + " not out when near"); });
                // Power asks for the island's Power card (page 13, "power")
                var gotView = null;
                home.viewRequested.connect(function (p, v) { gotView = [p, v]; });
                find(home, "notchPowerSlot").activated();
                if (!gotView || gotView[0] !== 13 || gotView[1] !== "power") bad.push("Power button did not ask for the Power card: " + gotView);
                // Wi-Fi and Bluetooth ask for their island cards (page 13), not the Settings window
                find(home, "notchWifiSlot").activated();
                if (!gotView || gotView[1] !== "wifi") bad.push("Wi-Fi button did not ask for the Wi-Fi card: " + gotView);
                find(home, "notchBluetoothSlot").activated();
                if (!gotView || gotView[1] !== "bluetooth") bad.push("Bluetooth button did not ask for the Bluetooth card: " + gotView);
                if (Quickshell.env("SHOT")) home.grabToImage(function (r) { r.saveToFile(Quickshell.env("SHOT") + "/home-buttons.png"); });
                // Do not disturb toggles the shell's DND and lights while on.
                find(home, "notchDndSlot").activated();
                if (FakeS.Flags.dnd !== true || !find(home, "notchDnd").lit) bad.push("DND button did not turn DND on / light up");
                find(home, "notchDndSlot").activated();
                if (FakeS.Flags.dnd !== false) bad.push("DND button did not turn DND off");
                if (Math.abs(find(home, "notchReveal").glyphRotation - 180) > 0.1) bad.push("arrow did not turn");
                // Cursor gone: they tuck back in. Then the arrow pins them out.
                home.near = false;
                phase = 3;
            } else if (phase === 3) {
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("did not tuck back in");
                // The arrow (owner's bugs, 2026-12-23): with the cursor on it, out -> a tap closes them at
                // once; another tap opens them; leaving closes them; leaving after an arrow close never reopens.
                home.near = true;
                if (!home.revealed) bad.push("cursor near did not reveal");
                find(home, "notchReveal").activated();
                if (home.revealed || home.pinned) bad.push("arrow tap did not close them: pinned=" + home.pinned + " revealed=" + home.revealed);
                find(home, "notchReveal").activated();
                if (!home.revealed || home.pinned) bad.push("arrow tap did not open them (or pinned them)");
                find(home, "notchReveal").activated();
                home.nearHoverChanged();   // the cursor leaves (no real cursor here, so nothing is hovered)
                if (home.revealed || home.near || home.held) bad.push("leaving after an arrow close reopened or kept state: near=" + home.near + " held=" + home.held);
                phase = 4;
            } else if (phase === 4) {
                if (slotShown("notchSettings") || slotShown("notchStats")) bad.push("buttons out after leaving");
                // Closing the dashboard (the page hides) resets it.
                home.visible = false; home.visible = true;
                if (home.pinned || home.revealLevel !== 0) bad.push("closing did not reset the reveal: pinned=" + home.pinned + " near=" + home.near + " level=" + home.revealLevel);
                // ...and the reveal still works after a close.
                home.near = true;
                phase = 5; step.interval = 600;
            } else if (phase === 5) {
                if (!slotShown("notchSettings") || !slotShown("notchStats")) bad.push("reveal broken after a close");
                // ---- Step 3: left column ----
                ["notchLeft", "notchNowPlaying", "notchWave", "notchPrev", "notchPlay", "notchNext", "notchCalendar",
                 "notchMonthTitle", "notchMonthGrid", "notchMonthPrev", "notchMonthNext", "notchToday"]
                    .forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (find(home, "notchTrackTitle").text !== "Nothing playing") bad.push("no player: title is " + find(home, "notchTrackTitle").text);
                var now = new Date();
                if (find(home, "notchMonthTitle").text !== months[now.getMonth()] + " " + now.getFullYear()) bad.push("calendar not on this month: " + find(home, "notchMonthTitle").text);
                if (!find(home, "notchToday")) bad.push("today not circled");
                // A fake player and an event today + 2 days.
                FakeSvc.Players.active = fakePlayer;
                var d = new Date(now.getFullYear(), now.getMonth(), Math.min(now.getDate() + 2, 27));
                var iso = d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2);
                FakePill.Events.events = [{ date: iso }];
                phase = 6; step.interval = 300;
            } else if (phase === 6) {
                if (find(home, "notchTrackTitle").text !== "Midnight City") bad.push("title not the player's: " + find(home, "notchTrackTitle").text);
                if (find(home, "notchTrackArtist").text !== "M83") bad.push("artist not the player's");
                if (!find(home, "notchEventDot")) bad.push("no dot under the event day");
                find(home, "notchPlay").children.forEach(function () {});
                fakePlayer.togglePlaying();
                if (!home.playing) bad.push("play/pause did not reach the player");
                // Month arrows move the calendar; closing brings it back to this month.
                home.stepMonth(1);
                var t1 = find(home, "notchMonthTitle").text;
                home.visible = false; home.visible = true;
                var now2 = new Date();
                if (t1 === find(home, "notchMonthTitle").text) bad.push("month arrow did nothing");
                if (find(home, "notchMonthTitle").text !== months[now2.getMonth()] + " " + now2.getFullYear()) bad.push("closing did not return to this month");
                // ---- Step 4: middle column ----
                ["notchMiddle", "notchWeather", "notchTemp", "notchCondition", "notchUpNext"]
                    .forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (find(home, "notchTemp").text !== "--") bad.push("no weather yet but temp is " + find(home, "notchTemp").text);
                home.weather = fakeWeather;
                FakePill.Events.events = [];
                phase = 7; step.interval = 300;
            } else if (phase === 7) {
                if (find(home, "notchTemp").text !== "27°") bad.push("temp " + find(home, "notchTemp").text);
                if (find(home, "notchCondition").text !== "Partly Cloudy") bad.push("condition " + find(home, "notchCondition").text);
                if (find(home, "notchWeatherLine").text !== "Cupertino (auto) · H 31° L 22°") bad.push("weather line " + find(home, "notchWeatherLine").text);
                // The place, set from the dashboard (owner, 2026-12-23): tap, type, Enter saves; Esc cancels.
                home.startPlaceEdit();
                var ed = find(home, "notchPlaceEditor"), inp = find(home, "notchPlaceInput");
                if (!ed.visible || find(home, "notchPlace").visible) bad.push("tap did not open the place editor");
                inp.text = "  Port   Harcourt  ";
                inp.accepted();
                if (FakeS.Flags.islandWeatherPlace !== "Port Harcourt") bad.push("Enter did not save the place: " + JSON.stringify(FakeS.Flags.islandWeatherPlace));
                if (ed.visible) bad.push("editor still open after Enter");
                if (find(home, "notchWeatherLine").text.indexOf("(auto)") >= 0) bad.push("typed place still says (auto)");
                home.startPlaceEdit();
                if (inp.text !== "Port Harcourt") bad.push("editor does not start from the saved place");
                if (!home.typing) bad.push("typing not reported while the place box is open (Esc would close the dashboard)");
                if (!find(home, "notchPlaceClose") || !find(home, "notchPlaceClose").visible) bad.push("no close (✕) on the place box");
                home.editingPlace = false;
                if (home.typing) bad.push("typing still reported after closing the box");
                if (FakeS.Flags.islandWeatherPlace !== "Port Harcourt") bad.push("cancel changed the place");
                home.startPlaceEdit(); inp.text = ""; inp.accepted();
                if (FakeS.Flags.islandWeatherPlace !== "") bad.push("clearing did not go back to automatic");
                if (String(home.weatherArt).indexOf("partly-day.png") < 0) bad.push("weather picture " + home.weatherArt);
                if (!find(home, "notchNothingNext").visible) bad.push("no events but 'Nothing coming up' hidden");
                // A meeting in 4 minutes with a link, and a later one without.
                var n = new Date(), soon = new Date(n.getTime() + 4 * 60000), later = new Date(n.getTime() + 3 * 3600000);
                function iso(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
                function hm(d) { return ("0" + d.getHours()).slice(-2) + ":" + ("0" + d.getMinutes()).slice(-2); }
                FakePill.Events.events = [{ date: iso(soon), time: hm(soon), text: "Design review https://meet.google.com/abc" },
                                          { date: iso(later), time: hm(later), text: "Gym" }];
                phase = 8; step.interval = 300;
            } else if (phase === 8) {
                var e0 = find(home, "notchEvent0"), j0 = find(home, "notchJoin0"), j1 = find(home, "notchJoin1");
                if (!e0) bad.push("no first event");
                else {
                    var t0 = texts(e0, []);
                    if (t0.indexOf("Design review") < 0) bad.push("first event title " + JSON.stringify(t0));
                    if (!t0.some(function (x) { return /^In [345] min · /.test(x); })) bad.push("first event time " + JSON.stringify(t0));
                }
                if (!j0 || !j0.visible) bad.push("no Join on the meeting");
                if (j1 && j1.visible) bad.push("Join on an event without a link");
                if (find(home, "notchNothingNext").visible) bad.push("'Nothing coming up' shown with events");
                // ---- Polish: a picked calendar day shows its own events ----
                var n2 = new Date(), soon2 = new Date(n2.getTime() + 4 * 60000), later2 = new Date(n2.getTime() + 3 * 3600000);
                function iso2(d) { return d.getFullYear() + "-" + ("0" + (d.getMonth() + 1)).slice(-2) + "-" + ("0" + d.getDate()).slice(-2); }
                var empty = new Date(n2.getTime() + 9 * 86400000);
                home.pickedDay = iso2(empty);
                if (find(home, "notchUpNextTitle").text === "Up Next") bad.push("picked day did not rename Up Next");
                if (find(home, "notchNothingNext").text !== "Nothing on this day" || !find(home, "notchNothingNext").visible) bad.push("empty picked day: " + find(home, "notchNothingNext").text);
                if (!find(home, "notchPickedDay")) bad.push("picked day not marked on the calendar");
                home.pickedDay = iso2(later2);
                if (iso2(later2) !== iso2(n2) && texts(find(home, "notchEvent0"), []).indexOf("Gym") < 0) bad.push("picked day does not list its event");
                home.pickedDay = "";
                if (find(home, "notchUpNextTitle").text !== "Up Next") bad.push("unpicked day is not Up Next again");
                if (find(home, "notchClaudeRing").width < 60) bad.push("Claude ring still small: " + find(home, "notchClaudeRing").width);
                // ---- Step 5: right column (timer) ----
                if (!find(home, "notchRight")) bad.push("missing notchRight");
                home.timers = fakeTimers;
                phase = 9; step.interval = 200;
            } else if (phase === 9) {
                var chips = find(home, "notchTimerChips");
                if (!chips || !chips.visible) bad.push("no chips at rest");
                ["notchTimer5", "notchTimer15", "notchTimer25"].forEach(function (n) { if (!find(home, n)) bad.push("missing " + n); });
                if (find(home, "notchTimerRunning").visible) bad.push("countdown shown with no timer");
                fakeTimers.start(300, "5m");
                phase = 10; step.interval = 200;
            } else if (phase === 10) {
                if (find(home, "notchTimerChips").visible) bad.push("chips still shown while a timer runs");
                if (find(home, "notchTimerText").text !== "05:00") bad.push("countdown " + find(home, "notchTimerText").text);
                if (texts(find(home, "notchTimerToggle"), []).indexOf("Pause") < 0) bad.push("no Pause while running");
                fakeTimers.toggle(fakeTimers.soonest.id);
                phase = 11;
            } else if (phase === 11) {
                if (texts(find(home, "notchTimerToggle"), []).indexOf("Resume") < 0) bad.push("no Resume while paused");
                fakeTimers.ring();
                phase = 12;
            } else if (phase === 12) {
                if (find(home, "notchTimerText").text !== "Time's up") bad.push("ringing shows " + find(home, "notchTimerText").text);
                if (texts(find(home, "notchTimerStop"), []).indexOf("Dismiss") < 0) bad.push("no Dismiss while ringing");
                fakeTimers.dismiss(fakeTimers.soonest.id);
                phase = 13;
            } else if (phase === 13) {
                if (!find(home, "notchTimerChips").visible) bad.push("chips not back after dismiss");
                // ---- Step 5: Claude usage ring ----
                if (!find(home, "notchClaude")) bad.push("missing notchClaude");
                home.usageFile = Qt.resolvedUrl("claude-usage-missing.json").toString().replace("file://", "");
                phase = 14; step.interval = 400;
            } else if (phase === 14) {
                if (!find(home, "notchClaudeEmpty").visible) bad.push("no data but 'No usage data yet' hidden");
                home.usageFile = Qt.resolvedUrl("claude-usage.json").toString().replace("file://", "");
                phase = 15; step.interval = 600;
            } else if (phase === 15) {
                if (find(home, "notchClaudeEmpty").visible) bad.push("'No usage data yet' shown with data");
                if (find(home, "notchClaudePct").text !== "58%") bad.push("ring shows " + find(home, "notchClaudePct").text);
                if (!/^2h 2[34]m left$/.test(find(home, "notchClaudeLeft").text)) bad.push("time left " + find(home, "notchClaudeLeft").text);
                if (find(home, "notchClaudeWeekly").text !== "Weekly 31%") bad.push("weekly " + find(home, "notchClaudeWeekly").text);
                // ---- Step 6: Stats card ----
                home.resources = fakeResources;
                find(home, "notchStatsCard").probeEnabled = false;   // the test feeds the readings
                find(home, "notchStatsCard").pingEnabled = false;    // and never pings
                if (find(home, "notchStatsCard").shown) bad.push("stats card reads the machine on Home");
                if (home.view !== "home") bad.push("not on Home");
                find(home, "notchStatsSlot").activated();
                phase = 16; step.interval = 300;
            } else if (phase === 16) {
                if (home.view !== "stats") bad.push("Stats button did not open Stats");
                if (!find(home, "notchStatsBody").visible || find(home, "notchHomeBody").visible) bad.push("Stats card not swapped in for Home");
                const card = find(home, "notchStatsCard");
                if (!card.shown) bad.push("stats card not reading while it shows");
                card.take(JSON.stringify({ cpu: { pct: 12.4, cores: [10, 95, 30, 20], ghz: 2.1, temp: 52, top: [{ name: "firefox", pct: 9.5 }, { name: "quickshell", pct: 4 }] },
                    mem: { total: 16 * 1073741824, apps: 8 * 1073741824, cache: 4 * 1073741824, free: 4 * 1073741824, swapTotal: 8 * 1073741824, swapUsed: 0, top: [] },
                    disk: { total: 500 * 1073741824, used: 480 * 1073741824, read: 0, write: 2048 },
                    gpu: { kind: "clock", pct: 27, mhz: 300, maxMhz: 1100 }, net: { down: 2516582, up: 1024, iface: "wlan0" },
                    temps: [{ chip: "coretemp", label: "Package id 0", c: 52 }], fans: [{ rpm: 2200, max: 5800 }],
                    battery: { pct: 8, status: "Discharging", minutes: 20, health: 73 }, uptime: 7955, load: [1.5, 1.2, 1.0] }));
                if (texts(find(home, "notchRingCpu"), []).join(" | ").indexOf("12%") < 0) bad.push("cpu ring " + texts(find(home, "notchRingCpu"), []).join(" | "));
                if (texts(find(home, "notchRingMem"), []).join(" | ").indexOf("50%") < 0 || texts(find(home, "notchRingMem"), []).join(" | ").indexOf("8.0 / 16.0 GB") < 0) bad.push("memory ring " + texts(find(home, "notchRingMem"), []).join(" | "));
                if (find(home, "notchRingDisk").ringTint.toString() !== "#e24b4a") bad.push("a 96% full disk is not red: " + find(home, "notchRingDisk").ringTint);
                if (find(home, "notchCoreBars").children.length < 4) bad.push("no bar per core");
                if (texts(find(home, "notchTileBattery"), []).join(" | ").indexOf("20 min left") < 0) bad.push("battery tile " + texts(find(home, "notchTileBattery"), []).join(" | "));
                if (texts(find(home, "notchTileUptime"), []).join(" | ").indexOf("2h 12m") < 0) bad.push("uptime tile " + texts(find(home, "notchTileUptime"), []).join(" | "));
                if (texts(find(home, "notchStatsGraph"), []).join(" | ").indexOf("↓ 2.4 MB/s") < 0) bad.push("network speed " + texts(find(home, "notchStatsGraph"), []).join(" | "));
                // a tap on the CPU ring shows the CPU graph with the busiest apps; again, back to the network
                find(home, "notchRingCpu").tapped();
                if (card.graphMetric !== "cpu" || texts(find(home, "notchGraphFooter"), []).join(" | ").indexOf("firefox  9.5%") < 0) bad.push("CPU ring did not show the CPU graph and apps: " + texts(find(home, "notchGraphFooter"), []).join(" | "));
                // quit keys: an ordinary app has one, the shell never; one tap only asks (never tapped twice here)
                if (!find(home, "notchQuit-firefox") || !find(home, "notchQuit-firefox").visible) bad.push("no quit key for firefox");
                if (find(home, "notchQuit-quickshell") && find(home, "notchQuit-quickshell").visible) bad.push("a quit key for the shell");
                card.quitTap("quickshell");
                if (card.quitAsk !== "") bad.push("asked to quit the shell");
                card.quitTap("firefox");
                if (card.quitAsk !== "firefox" || texts(find(home, "notchQuit-firefox"), []).join("") !== "Quit?") bad.push("first tap did not ask: " + card.quitAsk);
                card.quitAsk = "";
                // the power tile names the mode; the load moved under the uptime
                if (!/POWER \| (Saver|Balanced|Performance) \| Tap to change/.test(texts(find(home, "notchTilePower"), []).join(" | "))) bad.push("power tile " + texts(find(home, "notchTilePower"), []).join(" | "));
                if (texts(find(home, "notchTileUptime"), []).join(" | ").indexOf("Load 1.50") < 0) bad.push("no load under the uptime");
                find(home, "notchRingCpu").tapped();
                if (card.graphMetric !== "net") bad.push("second tap did not go back to the network");
                // closing and opening again: the cached reading shows at once, dimmed until a fresh one
                home.view = "home";
                home.view = "stats";
                if (card.fresh) bad.push("reopened card claims a fresh reading before any came");
                if (texts(find(home, "notchRingCpu"), []).join(" | ").indexOf("12%") < 0) bad.push("reopened card lost the cached CPU reading");
                card.take(JSON.stringify({ cpu: { pct: 40, cores: [40], ghz: 2, temp: 50, top: [] }, mem: { total: 10, apps: 5, cache: 1, free: 4, swapTotal: 0, swapUsed: 0, top: [] },
                    disk: { total: 10, used: 5, read: 0, write: 0 }, gpu: null, net: { down: 0, up: 0, iface: "" }, temps: [], fans: [], battery: null, uptime: 60, load: [0, 0, 0] }));
                if (!card.fresh || texts(find(home, "notchRingCpu"), []).join(" | ").indexOf("40%") < 0) bad.push("fresh reading not shown");
                // the hour view with no history yet says so
                card.range = "1h";
                if (!find(home, "notchGraphEmpty").visible) bad.push("empty hour shows no note");
                card.range = "1m";
                // The left pill names Stats; the Stats button became Home and stays out.
                if (find(home, "notchTabName").text !== "Stats") bad.push("left pill does not name Stats");
                if (find(home, "notchStats").icon !== "home") bad.push("Stats button did not turn into Home");
                if (!find(home, "notchStatsSlot").staysOut || !slotShown("notchStats")) bad.push("Home button not kept out on Stats");
                // Tapping it goes back Home (then Stats again for the checks below).
                find(home, "notchStatsSlot").activated();
                if (home.view !== "home") bad.push("Home button did not go back Home");
                // Home tab goes back; the card stops reading.
                home.view = "home";
                if (find(home, "notchStatsCard").shown) bad.push("stats card still reading back on Home");
                if (find(home, "notchTabName").text !== "Home") bad.push("back on Home the left pill does not say Home");
                if (find(home, "notchStats").icon !== "stats" || find(home, "notchStatsSlot").staysOut) bad.push("back on Home the button is not Stats again");
                // ---- C1: the Calendar card ----
                find(home, "notchCalendarButtonSlot").activated();
                if (home.view !== "calendar") bad.push("Calendar button did not open the Calendar card");
                if (!find(home, "notchCalendarBody").visible || find(home, "notchHomeBody").visible) bad.push("Calendar card not swapped in for Home");
                if (find(home, "notchTabName").text !== "Calendar") bad.push("left pill does not name Calendar");
                if (find(home, "notchCalendarButton").icon !== "home" || !find(home, "notchCalendarButtonSlot").staysOut) bad.push("Calendar button did not turn into a kept-out Home");
                if (find(home, "notchScheduleTitle").text !== "Today") bad.push("schedule does not start on today: " + find(home, "notchScheduleTitle").text);
                // The day tile (owner's reference): the picked day, at the far right; it steps aside for the form.
                home.pickedDay = "2027-03-04";
                if (!find(home, "notchDayTile").visible || find(home, "notchTileDay").text !== "4" || find(home, "notchTileMonth").text !== "March" || find(home, "notchTileWeekday").text !== "Thursday")
                    bad.push("day tile: " + find(home, "notchTileMonth").text + " " + find(home, "notchTileDay").text + " " + find(home, "notchTileWeekday").text);
                home.openForm(null);
                if (find(home, "notchDayTile").visible) bad.push("day tile still shown over the form");
                home.closeForm();
                home.pickedDay = "";
                // Weather on the Calendar card: the picked day's forecast, none for a day without one.
                var oldFc = fakeWeather.forecast;
                fakeWeather.forecast = [{ date: "2027-03-04", code: 61, tempMax: 28.2, tempMin: 19 }];
                home.pickedDay = "2027-03-05";
                if (find(home, "notchDayWeather").visible) bad.push("weather shown for a day with no forecast");
                home.pickedDay = "2027-03-04";
                var wx = find(home, "notchDayWeather");
                if (!wx.visible || find(home, "notchDayTemp").text !== "28°" || find(home, "notchDayHiLo").text !== "H 28° L 19°")
                    bad.push("picked day's weather: " + find(home, "notchDayTemp").text + " / " + find(home, "notchDayHiLo").text);
                // Today matches Home: the condition now, not the day's summary (owner's find, 2026-12-23).
                var t0 = home.todayIso;
                fakeWeather.forecast = [{ date: t0, code: 61, tempMax: 30, tempMin: 20 }];
                home.pickedDay = "";
                if (find(home, "notchDayWeatherText").text !== find(home, "notchCondition").text)
                    bad.push("today's condition differs from Home: " + find(home, "notchDayWeatherText").text + " vs " + find(home, "notchCondition").text);
                if (find(home, "notchDayWxArt").source.toString() !== find(home, "notchWeatherArt").source.toString())
                    bad.push("today's picture differs from Home");
                if (find(home, "notchDayTemp").text !== find(home, "notchTemp").text) bad.push("today's temperature differs from Home");
                home.pickedDay = "2027-03-04";
                fakeWeather.forecast = oldFc;
                FakePill.Events.events = [{ id: 7, date: "2027-03-04", time: "09:30", endTime: "10:00", text: "Dentist" }];
                home.pickedDay = "2027-03-04";
                var si = find(home, "notchScheduleItem0");
                if (!si || texts(si, []).indexOf("Dentist") < 0 || texts(si, []).indexOf("9:30 AM – 10:00 AM") < 0) bad.push("picked day's schedule: " + (si ? JSON.stringify(texts(si, [])) : "none"));
                // Online Accounts: their events show with the calendar's colour; Accounts opens the sign-in window.
                FakeSvc.OnlineCalendars.events = [{ id: "g:1", date: "2027-03-04", time: "08:00", endTime: "", text: "Google standup", colour: "#33b679", calendar: "Work" }];
                var g0 = find(home, "notchScheduleItem0");
                if (!g0 || texts(g0, []).indexOf("Google standup") < 0) bad.push("synced event not in the schedule: " + (g0 ? JSON.stringify(texts(g0, [])) : "none"));
                if (!find(home, "notchScheduleItem1")) bad.push("local event lost when a synced one arrived");
                if (!find(home, "notchAccounts")) bad.push("no Accounts button on the Calendar card");
                FakeSvc.OnlineCalendars.openAccounts();
                FakeSvc.OnlineCalendars.events = [];
                // ---- C2: add an event (own list, then a synced calendar) ----
                FakePill.Events.events = [];
                home.openForm(null);
                if (!find(home, "notchEventForm").visible || find(home, "notchScheduleList").visible) bad.push("form did not replace the list");
                if (!home.typing) bad.push("typing not reported while the form is open");
                home.saveForm();
                if (home.formError !== "Add a title" || !home.formOpen) bad.push("empty title saved or no message: " + home.formError);
                find(home, "notchFormTitle").text = "Dentist";
                find(home, "notchFormStart").text = "2pm";
                find(home, "notchFormEnd").text = "3:15pm";
                home.formRemind = 30;
                home.saveForm();
                var added = FakePill.Events.events[0];
                if (!added || added.text !== "Dentist" || added.time !== "14:00" || added.endTime !== "15:15" || added.remind !== 30 || added.date !== "2027-03-04")
                    bad.push("added event: " + JSON.stringify(added));
                if (home.formOpen || home.typing) bad.push("form still open after saving");
                // Repeat (owner, 2026-12-23): a weekly event shows the next week too, and deletes as a series.
                home.openForm(null);
                find(home, "notchFormTitle").text = "Gym class";
                find(home, "notchFormStart").text = "7";
                home.formRepeat = "weekly";
                home.saveForm();
                var gym = FakePill.Events.events[FakePill.Events.events.length - 1];
                if (!gym || gym.repeat !== "weekly") bad.push("repeat not saved: " + JSON.stringify(gym));
                home.pickedDay = "2027-03-11";
                var g = schedOf(home).filter(function (x) { return x.title === "Gym class"; });
                if (g.length !== 1 || g[0].date !== "2027-03-11") bad.push("weekly event not on the next week: " + JSON.stringify(g));
                home.deleteEvent(g[0]);
                if (FakePill.Events.events.some(function (e) { return e.text === "Gym class"; })) bad.push("series not deleted");
                home.pickedDay = "2027-03-04";
                FakeSvc.OnlineCalendars.calendars = [{ name: "Work", colour: "#33b679", backend: "caldav", uid: "cal1", writable: true },
                                                     { name: "Holidays", colour: "#888", backend: "caldav", uid: "cal2", writable: false }];
                home.openForm(null);
                if (!find(home, "notchFormCal0") || find(home, "notchFormCal1")) bad.push("calendar choices are not just the writable ones");
                // Owner's bug (2026-12-23): with many calendars the buttons fell off the card. They sit in the title row.
                var sv = find(home, "notchFormSave"), sp = sv.mapToItem(home, 0, 0);
                if (!sv.visible || sp.y < 0 || sp.y + sv.height > home.height) bad.push("Add button off the card: y=" + sp.y);
                find(home, "notchFormTitle").text = "Team lunch";
                home.formAllDay = true;
                home.formCalendar = "cal1";
                home.saveForm();
                var w = FakeSvc.OnlineCalendars.writes[FakeSvc.OnlineCalendars.writes.length - 1];
                if (!w || w.action !== "add" || w.calendar !== "cal1" || !w.allDay || w.title !== "Team lunch" || w.date !== "2027-03-04")
                    bad.push("synced add: " + JSON.stringify(w));
                // ---- C4: edit and delete ----
                var item = schedOf(home)[0];
                home.openForm(item);
                if (find(home, "notchFormTitle").text !== "Dentist" || find(home, "notchFormStart").text !== "14:00" || home.formRemind !== 30) bad.push("edit form not filled from the event");
                find(home, "notchFormTitle").text = "Dentist (moved)";
                find(home, "notchFormStart").text = "16:00";
                home.saveForm();
                if (FakePill.Events.events.length !== 1 || FakePill.Events.events[0].text !== "Dentist (moved)" || FakePill.Events.events[0].time !== "16:00")
                    bad.push("edit: " + JSON.stringify(FakePill.Events.events));
                home.deleteEvent(schedOf(home)[0]);
                if (FakePill.Events.events.length !== 0) bad.push("delete left the event");
                FakeSvc.OnlineCalendars.events = [{ id: "cal1:u9:2027-03-04", uid: "u9", calendarUid: "cal1", writable: true, recurring: false, date: "2027-03-04", time: "08:00", endTime: "", text: "Sync", remind: -1 },
                                                  { id: "cal1:r1:2027-03-04", uid: "r1", calendarUid: "cal1", writable: true, recurring: true, date: "2027-03-04", time: "09:00", endTime: "", text: "Weekly", remind: -1 }];
                var n0 = FakeSvc.OnlineCalendars.writes.length;
                home.deleteEvent(schedOf(home)[0]);
                w = FakeSvc.OnlineCalendars.writes[FakeSvc.OnlineCalendars.writes.length - 1];
                if (!w || w.action !== "delete" || w.uid !== "u9" || w.calendar !== "cal1") bad.push("synced delete: " + JSON.stringify(w));
                home.deleteEvent(schedOf(home)[1]);
                if (FakeSvc.OnlineCalendars.writes.length !== n0 + 1) bad.push("a repeating synced event was deleted from the island");
                FakeSvc.OnlineCalendars.events = [];
                FakeSvc.OnlineCalendars.calendars = [];
                home.pickedDay = "";
                find(home, "notchCalendarButtonSlot").activated();
                if (home.view !== "home") bad.push("Home button did not leave the Calendar card");
                // Stats again, then the dashboard closes: back to Home, monitor off, reveal reset.
                home.view = "stats";
                home.pinned = true;
                home.pickedDay = "2026-01-01";
                home.shown = false;
                if (home.pickedDay !== "") bad.push("closing did not clear the picked day");
                if (home.view !== "home") bad.push("closing did not return to Home");
                if (fakeResources.watchers !== 0) bad.push("monitor watched after closing");
                if (home.pinned) bad.push("closing (shown) did not reset the reveal");
                var before = FakeSvc.OnlineCalendars.refreshes;
                home.shown = true;
                if (FakeSvc.OnlineCalendars.refreshes !== before + 1) bad.push("opening did not refresh Online Accounts");
                console.log("RESULT NOTCHHOME " + (bad.length ? "bad " + bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|Cannot assign' || true)"
if [ -n "$errors" ]; then printf '%s\n' "$errors"; echo "DONE bad=1 (load errors)"; exit 1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHHOME ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHHOME' || printf '%s\n' "$log" | tail -15
    echo "DONE bad=1"; exit 1
fi
dash="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
for want in 'NHJ.scaleFor(IslandConfig.s("shelfWidth"))' 'u: panel.notchScale' 'enabled: panel.expanded && !panel.notchTyping' 'onTypingChanged: panel.notchTyping = typing' 'NotchHome.NotchHome' 'notchHome /* YEMI-Shell: one Home */' 'if(index===2){notchGo(0,"stats");return}' 'NotchBar shape follows' 'NotchBar spring' 'objectName: "notchNav"' 'Region { item: notchNav; radius: 22 }' 'onNotchViewRequestChanged' 'notchMusic /* YEMI-Shell: one media player */' 'NotchMusic.NotchMusic' 'NotchBar music fixed size'; do
    grep -qF "$want" "$dash" || { echo "rosa dashboard is not patched: missing $want (run qi/tools/qi-yemi.py)"; echo "DONE bad=1"; exit 1; }
done
grep -qF 'wideKind==="" || wideKind==="media" || win.showTakes){toggleDashboardFromPointer()' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && [ ! -e "$qs_root/qi/island-shelf/ShelfMedia.qml" ] && [ ! -e "$qs_root/qi/island-shelf/FloatingMusic.qml" ] && [ ! -e "$qs_root/qi/island-shelf/QueueShelf.qml" ] \
  && ! grep -rqwE "ShelfMedia|FloatingMusic|QueueShelf" --include=*.qml "$qs_root/qi" \
  || { echo "rosa: tap-to-dashboard patch missing, or YEMI SHELL's media player is back (qi-yemi.py)"; echo "DONE bad=1"; exit 1; }
# One Home, Stats and Calendar (owner, 2026-12-24): rosa's and YEMI SHELL's duplicates stay gone.
for gone in qi/island-shelf/HomeEditor.qml qi/island-shelf/ShelfStats.qml qi/rosa/panels/SysRings.qml qi/rosa/panels/Procs.qml qi/rosa/panels/Calendar.qml; do
    [ ! -e "$qs_root/$gone" ] || { echo "duplicate is back: $gone (qi-yemi.py onlyowner*)"; echo "DONE bad=1"; exit 1; }
done
grep -qF 'YEMI-Shell: one Stats and Calendar' "$qs_root/qi/RosaIntegration.qml" || { echo "rosa panels not routed to the owner's cards"; echo "DONE bad=1"; exit 1; }
# Regression (2026-12-23): a second `visible:` on rosa's floating buttons made the whole dashboard fail
# to load ("Property value set multiple times"), which took the Mac style down. One binding only.
nav="$(awk '/id:navigation$/{f=1} f&&/HoverHandler/{exit} f' "$dash" | grep -c 'visible:' || true)"
[ "$nav" = "1" ] || { echo "rosa's navigation item sets visible $nav times (must be 1)"; echo "DONE bad=1"; exit 1; }
# The morph (polish): the body waits until the window is on screen, and Hyprland's own pop-in is off for
# the dashboard, or it pops up over the notch instead of growing out of it.
grep -qF 'panel.surfaceFrames>=2)geometryExpanded=true' "$dash" || { echo "rosa dashboard: morph patch missing (qi-yemi.py rosanotchmorph)"; echo "DONE bad=1"; exit 1; }
grep -qF 'namespace = "yemi-shell-island-dashboard"' "$qs_root/../hypr/modules/shell-layers.lua" || { echo "hypr: no no_anim rule for the dashboard (shell-layers.lua)"; echo "DONE bad=1"; exit 1; }
# Hover (owner's bug, traced live 2026-12-23): the reveal must follow the combined cursorNear, not each
# HoverHandler's own hoveredChanged (that read a stale combined value and closed under a still cursor).
nh="$qs_root/qi/yemi/notchhome/NotchHome.qml"
grep -qF 'onCursorNearChanged: nearHoverChanged()' "$nh" && ! grep -qF 'onHoveredChanged: root.nearHoverChanged()' "$nh" \
    || { echo "NotchHome: the reveal is not driven by cursorNear"; echo "DONE bad=1"; exit 1; }
# Meeting heads-up on rosa's resting island (2026-12-23): badge, flash, and taps that join.
iw="$qs_root/qi/rosa/overlays/IslandWindow.qml"
[ "$(grep -c 'hub.kind==="meeting" && QsSvc.Reminders.meeting!==null' "$iw")" = 2 ] && grep -qF 'return "meeting";' "$qs_root/qi/rosa/overlays/Island.qml" \
    || { echo "rosa island: meeting heads-up patches missing (qi-yemi.py rosameeting*)"; echo "DONE bad=1"; exit 1; }
echo "DONE bad=0"
