// Rosa's NotchBar-style Home (qi/yemi/notchhome/notchhome.js; docs/ISLAND-DASHBOARD.md).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchhome/notchhome.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={px,batteryLabel,ICONS,WIDTH,HEIGHT,HEADER,HIDDEN,HIDE_DELAY,STAGGER,revealed,shownAt,levelFor,sweepMs,settingsPage,isoDate,monthTitle,shiftMonth,monthGrid,eventDays,trackTitle,trackArtist,WEEKDAYS,weatherLine,tempLabel,minutesOf,clock12,meetingLink,eventTitle,whenLabel,upNext,weatherIcon,TIMER_CHIPS,chipLabel,timerState,countdown,epochOf,leftLabel,usageView,VIEWS,normView,viewSize,memLabel,pctLabel,sparkPoints,VIEW_META,viewMeta,cardFor,slotIcon,slotTarget,slotStaysOut,dayEvents,dayTitle,pickDay,arrowTap,cleanPlace,cityLabel,daySchedule,scaleFor,parseTime,REMIND_CHOICES,remindLabel,formError,canEdit,withLink,dayWeather,forecastMap,dayWeatherLine,dayTemp,dayLook,dayTile,liftView,LIFT_VIEWS,CARD_PAD,CARD_GAP,HOME_COLS,HOME_ROWS,HOME_GROW,FRAME_NUDGE,CAL_CARDS};", C);
const N = C.N;

test("Home is 800 x 368 with a 30 px top row", () => {
    assert.strictEqual(N.WIDTH, 800);
    assert.strictEqual(N.HEIGHT, 368);
    assert.strictEqual(N.HEADER, 30);
});

test("px scales and falls back to 1", () => {
    assert.strictEqual(N.px(14, 1.5), 21);
    assert.strictEqual(N.px(14, 0), 14);
});

test("battery label takes UPower's 0..1 or 0..100, clamps, and is empty without a battery", () => {
    assert.strictEqual(N.batteryLabel(true, 0.566), "57%");
    assert.strictEqual(N.batteryLabel(true, 57), "57%");
    assert.strictEqual(N.batteryLabel(true, 130), "100%");
    assert.strictEqual(N.batteryLabel(true, "x"), "0%");
    assert.strictEqual(N.batteryLabel(false, 0.8), "");
});

test("the top row's icons are real paths", () => {
    for (const k of ["home", "settings", "chevronLeft", "stats"]) assert.ok(/^M[\d.]/.test(N.ICONS[k] || ""), k);
});

test("reveal: pinned by the arrow or the cursor near", () => {
    assert.strictEqual(N.revealed(false, false), false);
    assert.strictEqual(N.revealed(true, false), true);
    assert.strictEqual(N.revealed(false, true), true);
});

test("Settings, Stats and the quick buttons hide behind the arrow, Settings nearest", () => {
    assert.strictEqual(JSON.stringify(N.HIDDEN), JSON.stringify(["settings", "stats", "calendar", "wifi", "bluetooth", "sound", "dnd", "lock", "power"]));
    for (const id of N.HIDDEN) assert.ok(/^M[\d.]/.test(N.ICONS[id] || ""), "icon for " + id);
});

test("quick buttons open the right Settings page; others are not Settings links", () => {
    assert.strictEqual(N.settingsPage("wifi"), "wifi");
    assert.strictEqual(N.settingsPage("bluetooth"), "bluetooth");
    assert.strictEqual(N.settingsPage("sound"), "sound");
    assert.strictEqual(N.settingsPage("settings"), "");
    assert.strictEqual(N.settingsPage("lock"), null);
    assert.strictEqual(N.settingsPage("dnd"), null);
    assert.strictEqual(N.settingsPage("toString"), null);
});

test("all the buttons still come out in well under half a second", () => {
    assert.ok(N.sweepMs() <= 450, "sweep " + N.sweepMs());
});

test("buttons come out one by one, nearest the arrow first, and tuck in the reverse order", () => {
    // level rising 0 -> 2: settings (0) appears before stats (1)
    assert.deepStrictEqual([0, 0.4, 0.6, 1.4, 1.6, 2].map(l => [N.shownAt(l, 0), N.shownAt(l, 1)].join()),
        ["false,false", "false,false", "true,false", "true,false", "true,true", "true,true"]);
    // falling 2 -> 0: stats goes first
    assert.strictEqual(N.shownAt(1.4, 1), false);
    assert.strictEqual(N.shownAt(1.4, 0), true);
});

test("level is all out when revealed, none when not; sweep scales with the button count", () => {
    assert.strictEqual(N.levelFor(true), N.HIDDEN.length);
    assert.strictEqual(N.levelFor(false), 0);
    assert.strictEqual(N.sweepMs(), N.HIDDEN.length * N.STAGGER);
    assert.ok(N.HIDE_DELAY >= 300, "a quick brush past does not tuck them in");
});

test("iso dates pad and roll over", () => {
    assert.strictEqual(N.isoDate(2026, 9, 31), "2026-10-31");
    assert.strictEqual(N.isoDate(2026, 11, 32), "2027-01-01");
});

test("month title and stepping months across years", () => {
    assert.strictEqual(N.monthTitle(2026, 9), "October 2026");
    assert.strictEqual(JSON.stringify(N.shiftMonth(2026, 11, 1)), JSON.stringify({ year: 2027, month: 0 }));
    assert.strictEqual(JSON.stringify(N.shiftMonth(2026, 0, -1)), JSON.stringify({ year: 2025, month: 11 }));
});

test("October 2026 grid matches the reference: starts Sun 27 Sep, today circled, 42 cells", () => {
    const g = N.monthGrid(2026, 9, "2026-10-31");
    assert.strictEqual(g.length, 42);
    assert.strictEqual(N.WEEKDAYS[0], "S");
    assert.strictEqual(g[0].day, 27); assert.strictEqual(g[0].inMonth, false);   // Sun 27 Sep
    assert.strictEqual(g[4].day, 1);  assert.strictEqual(g[4].inMonth, true);    // Thu 1 Oct
    const today = g.filter(c => c.isToday);
    assert.strictEqual(today.length, 1); assert.strictEqual(today[0].iso, "2026-10-31");
    assert.strictEqual(g[34].iso, "2026-10-31");                                  // Sat, 5th row
    assert.strictEqual(g[41].iso, "2026-11-07");
});

test("event days: single days and ranges, nothing else", () => {
    const g = N.monthGrid(2026, 9, "");
    const d = N.eventDays([{ date: "2026-10-03" }, { date: "2026-10-18", endDate: "2026-10-19" }, { date: "2027-01-01" }, null], g);
    assert.strictEqual(JSON.stringify(Object.keys(d).sort()), JSON.stringify(["2026-10-03", "2026-10-18", "2026-10-19"]));
    assert.strictEqual(JSON.stringify(N.eventDays(undefined, g)), "{}");
});

test("now playing text: track, artist list, fallbacks", () => {
    assert.strictEqual(N.trackTitle(null), "Nothing playing");
    assert.strictEqual(N.trackTitle({ trackTitle: "Midnight City" }), "Midnight City");
    assert.strictEqual(N.trackArtist({ trackArtist: "M83" }), "M83");
    assert.strictEqual(N.trackArtist({ trackArtist: ["A", "B"] }), "A, B");
    assert.strictEqual(N.trackArtist({ identity: "Spotify" }), "Spotify");
    assert.strictEqual(N.trackArtist(null), "");
});

test("weather line and temperature", () => {
    assert.strictEqual(N.weatherLine("Cupertino", 31.4, 22), "Cupertino · H 31° L 22°");
    assert.strictEqual(N.weatherLine("", 31, undefined), "H 31°");
    assert.strictEqual(N.weatherLine("Lagos", null, null), "Lagos");
    assert.strictEqual(N.tempLabel(26.6, true), "27°");
    assert.strictEqual(N.tempLabel(26.6, false), "--");
});

test("times: HH:MM to minutes, 12-hour clock like the reference", () => {
    assert.strictEqual(N.minutesOf("14:21"), 861);
    assert.strictEqual(N.minutesOf(""), -1);
    assert.strictEqual(N.clock12(861), "2:21 PM");
    assert.strictEqual(N.clock12(0), "12:00 AM");
    assert.strictEqual(N.clock12(12 * 60 + 5), "12:05 PM");
});

test("meeting link becomes Join; the title drops the link", () => {
    assert.strictEqual(N.meetingLink("Design review https://meet.google.com/abc-defg-hij"), "https://meet.google.com/abc-defg-hij");
    assert.strictEqual(N.meetingLink("Gym"), "");
    assert.strictEqual(N.meetingLink("call (https://zoom.us/j/1)."), "https://zoom.us/j/1");
    assert.strictEqual(N.eventTitle("Design review https://meet.google.com/x"), "Design review");
    assert.strictEqual(N.eventTitle("https://x.y"), "Event");
});

test("when labels, as in the reference", () => {
    const t = "2026-10-31", now = 14 * 60 + 17;
    assert.strictEqual(N.whenLabel({ date: t, time: "14:21" }, t, now), "In 4 min · 2:21 PM");
    assert.strictEqual(N.whenLabel({ date: t, time: "17:17" }, t, now), "5:17 PM");
    assert.strictEqual(N.whenLabel({ date: t, time: "14:00" }, t, now), "Now");
    assert.strictEqual(N.whenLabel({ date: t, time: "" }, t, now), "All day");
    assert.strictEqual(N.whenLabel({ date: "2026-11-01", time: "10:17" }, t, now), "Tomorrow, 10:17 AM");
    assert.strictEqual(N.whenLabel({ date: "2026-11-03", time: "09:00" }, t, now), "Tue 3, 9:00 AM");
});

test("Up Next: upcoming only, soonest first, at most 3, colours in turn", () => {
    const t = "2026-10-31", now = 14 * 60 + 17;
    const ev = [
        { date: "2026-11-01", time: "10:17", text: "Sprint planning" },
        { date: t, time: "17:17", text: "Gym" },
        { date: t, time: "14:21", endTime: "15:00", text: "Design review https://meet.google.com/x" },
        { date: t, time: "09:00", endTime: "10:00", text: "Standup (over)" },
        { date: "2026-10-30", text: "Yesterday" },
        { date: "2026-11-05", time: "09:00", text: "Fourth" }
    ];
    const u = N.upNext(ev, t, now);
    assert.strictEqual(JSON.stringify(u.map(x => x.title)), JSON.stringify(["Design review", "Gym", "Sprint planning"]));
    assert.strictEqual(u[0].link, "https://meet.google.com/x");
    assert.strictEqual(u[1].link, "");
    assert.strictEqual(u[0].when, "In 4 min · 2:21 PM");
    assert.strictEqual(JSON.stringify(u.map(x => x.colour)), JSON.stringify(["#c084fc", "#4ade80", "#60a5fa"]));
    assert.strictEqual(N.upNext([], t, now).length, 0);
    assert.strictEqual(N.upNext(undefined, t, now).length, 0);
});

test("Up Next: a multi-day event still running today counts", () => {
    const u = N.upNext([{ date: "2026-10-29", endDate: "2026-11-02", text: "Trip" }], "2026-10-31", 600);
    assert.strictEqual(u.length, 1);
    assert.strictEqual(u[0].when, "All day");
});

test("weather picture for each code, day and night, and every file exists", () => {
    assert.strictEqual(N.weatherIcon(0, true), "clear-day.png");
    assert.strictEqual(N.weatherIcon(1, false), "clear-night.png");
    assert.strictEqual(N.weatherIcon(2, true), "partly-day.png");
    assert.strictEqual(N.weatherIcon(63, true), "rain.png");
    assert.strictEqual(N.weatherIcon(95, true), "thunder.png");
    assert.strictEqual(N.weatherIcon(99, true), "hail.png");
    assert.strictEqual(N.weatherIcon(73, true), "snow.png");
    const dir = path.join(__dirname, "../../qi/island-shelf/icons/weather");
    for (let c = 0; c <= 99; c++) for (const d of [true, false])
        assert.ok(fs.existsSync(path.join(dir, N.weatherIcon(c, d))), c + " " + d);
});

test("timer chips are 5m, 15m, 25m like the reference", () => {
    assert.strictEqual(JSON.stringify(N.TIMER_CHIPS.map(N.chipLabel)), JSON.stringify(["5m", "15m", "25m"]));
});

test("timer state: chips when none, then running / paused / ringing", () => {
    assert.strictEqual(N.timerState(null), "idle");
    assert.strictEqual(N.timerState({ running: true }), "running");
    assert.strictEqual(N.timerState({ running: false }), "paused");
    assert.strictEqual(N.timerState({ running: false, ringing: true }), "ringing");
});

test("countdown text", () => {
    assert.strictEqual(N.countdown(299.2), "04:59");
    assert.strictEqual(N.countdown(0), "00:00");
    assert.strictEqual(N.countdown(3725), "1:02:05");
    assert.strictEqual(N.countdown(-5), "00:00");
});

test("Claude usage: reset times as epoch seconds, milliseconds or ISO", () => {
    assert.strictEqual(N.epochOf(1798000000), 1798000000);
    assert.strictEqual(N.epochOf(1798000000000), 1798000000);
    assert.strictEqual(N.epochOf("2026-12-23T12:00:00Z"), Date.parse("2026-12-23T12:00:00Z") / 1000);
    assert.ok(isNaN(N.epochOf("")));
});

test("Claude usage: time left like the reference", () => {
    assert.strictEqual(N.leftLabel(2 * 3600 + 24 * 60 + 5), "2h 24m left");
    assert.strictEqual(N.leftLabel(35 * 60), "35m left");
    assert.strictEqual(N.leftLabel(20), "<1m left");
});

test("Claude usage: the reference's 58% session, 2h 24m left, weekly 31%", () => {
    const now = 1798000000;
    const v = N.usageView(JSON.stringify({ rate_limits: {
        five_hour: { used_percentage: 57.6, resets_at: now + 2 * 3600 + 24 * 60 + 30 },
        seven_day: { used_percentage: 31.2, resets_at: now + 3 * 86400 } } }), now);
    assert.strictEqual(v.available, true);
    assert.strictEqual(v.session, 58);
    assert.strictEqual(v.sessionLeft, "2h 24m left");
    assert.strictEqual(v.weekly, 31);
});

test("Claude usage: a window that has reset reads 0; nothing saved reads unavailable", () => {
    const now = 1798000000;
    const v = N.usageView(JSON.stringify({ five_hour: { used_percentage: 90, resets_at: now - 10 } }), now);
    assert.strictEqual(v.session, 0);
    assert.strictEqual(v.sessionLeft, "window reset");
    assert.strictEqual(v.weekly, -1);
    assert.strictEqual(N.usageView("", now).available, false);
    assert.strictEqual(N.usageView("not json", now).available, false);
    assert.strictEqual(N.usageView("{}", now).available, false);
});

test("views: Stats a little bigger than Home (owner, 2026-12-24); unknown views fall back to Home", () => {
    // Home grows 34 px for its lifted cards' padding (layout A, owner 2026-12-24)
    assert.strictEqual(JSON.stringify(N.viewSize("home")), JSON.stringify({ width: 800, height: 402 }));
    assert.strictEqual(JSON.stringify(N.viewSize("stats")), JSON.stringify({ width: 880, height: 416 }));
    assert.strictEqual(N.normView("nope"), "home");
    assert.strictEqual(JSON.stringify(N.viewSize(undefined)), JSON.stringify(N.viewSize("home")));
});

test("views: the widget strip is one row of cards; its width follows the cards", () => {
    assert.strictEqual(JSON.stringify(N.viewSize("widgets")), JSON.stringify({ width: 1000, height: 194 }));
    assert.strictEqual(JSON.stringify(N.viewSize("widgets", 1, 640)), JSON.stringify({ width: 640, height: 194 }));
    // only the cards scale; rosa's 22 px page margins stay, so the cards always fit
    assert.strictEqual(JSON.stringify(N.viewSize("widgets", 1.25, 640)), JSON.stringify({ width: 789, height: 232 }));
    assert.strictEqual(JSON.stringify(N.viewSize("widgets", 0.77, 1000)), JSON.stringify({ width: 780, height: 160 }));
    assert.ok(N.viewSize("widgets", 0.77).height - 44 >= Math.round(150 * 0.77));
    // the width only applies to the strip
    assert.strictEqual(JSON.stringify(N.viewSize("home", 1, 640)), JSON.stringify({ width: 800, height: 402 }));
});

test("memory and percent labels like the reference", () => {
    assert.strictEqual(N.memLabel(4.9 * 1073741824, 15.2 * 1073741824), "4.9 / 15 GB");
    assert.strictEqual(N.memLabel(1, 0), "--");
    assert.strictEqual(N.pctLabel(0.123), "12%");
    assert.strictEqual(N.pctLabel(3), "100%");
    assert.strictEqual(N.pctLabel("x"), "--");
});

test("sparkline points span the box, high values near the top", () => {
    assert.strictEqual(N.sparkPoints([0.5], 100, 20).length, 0);
    const p = N.sparkPoints([0, 1, 0.5], 100, 20);
    assert.strictEqual(JSON.stringify(p), JSON.stringify([{ x: 0, y: 20 }, { x: 50, y: 0 }, { x: 100, y: 10 }]));
});

test("the left pill names the card shown", () => {
    assert.strictEqual(JSON.stringify(N.viewMeta("home")), JSON.stringify({ icon: "home", name: "Home" }));
    assert.strictEqual(N.viewMeta("stats").name, "Stats");
    assert.strictEqual(N.viewMeta("wifi").name, "Wi-Fi");
    assert.strictEqual(N.viewMeta("nope").name, "Home");
    assert.strictEqual(N.viewMeta("toString").name, "Home");
    for (const k of Object.keys(N.VIEW_META)) assert.ok(/^M[\d.]/.test(N.ICONS[N.VIEW_META[k].icon] || ""), "icon for " + k);
});

test("only buttons with a card open one (Stats today); actions do not", () => {
    assert.strictEqual(N.cardFor("stats"), "stats");
    assert.strictEqual(N.cardFor("home"), "");
    assert.strictEqual(N.cardFor("dnd"), "");
    assert.strictEqual(N.cardFor("lock"), "");
    assert.strictEqual(N.cardFor("settings"), "");
});

test("the tapped card button becomes Home, and back", () => {
    assert.strictEqual(N.slotIcon("stats", "home"), "stats");
    assert.strictEqual(N.slotIcon("stats", "stats"), "home");
    assert.strictEqual(N.slotTarget("stats", "home"), "stats");
    assert.strictEqual(N.slotTarget("stats", "stats"), "home");
    assert.strictEqual(N.slotStaysOut("stats", "stats"), true);
    assert.strictEqual(N.slotStaysOut("stats", "home"), false);
});

test("action buttons never turn into Home and never change the card", () => {
    for (const id of ["settings", "dnd", "lock"]) {
        assert.strictEqual(N.slotIcon(id, id), id);
        assert.strictEqual(N.slotTarget(id, "home"), "");
        assert.strictEqual(N.slotStaysOut(id, id), false);
    }
});

// ---- Polish: tap a calendar day to see its events in Up Next --------------------------------------
test("dayEvents lists the events on one day, timed ones in order, all-day first", () => {
    const ev = [
        { date: "2026-12-26", time: "15:00", endTime: "16:00", text: "Gym" },
        { date: "2026-12-26", time: "09:30", endTime: "10:00", text: "Standup https://meet.google.com/abc" },
        { date: "2026-12-26", time: "", endTime: "", text: "Boxing day" },
        { date: "2026-12-27", time: "10:00", endTime: "", text: "Other day" },
        { date: "2026-12-24", endDate: "2026-12-28", time: "", endTime: "", text: "Holiday" },
    ];
    const d = N.dayEvents(ev, "2026-12-26", 5);
    assert.strictEqual(JSON.stringify(d.map(e => e.title)), JSON.stringify(["Boxing day", "Holiday", "Standup", "Gym"]));
    assert.strictEqual(JSON.stringify(d.map(e => e.when)), JSON.stringify(["All day", "All day", "9:30 AM", "3:00 PM"]));
    assert.strictEqual(d[2].link, "https://meet.google.com/abc");
    assert.strictEqual(N.dayEvents(ev, "2026-12-26", 2).length, 2);
    assert.strictEqual(N.dayEvents(ev, "2026-12-30").length, 0);
    assert.strictEqual(N.dayEvents(undefined, "2026-12-26").length, 0);
    assert.notStrictEqual(d[0].colour, d[1].colour);
});

test("dayTitle names the picked day", () => {
    assert.strictEqual(N.dayTitle("2026-12-23", "2026-12-23"), "Today");
    assert.strictEqual(N.dayTitle("2026-12-24", "2026-12-23"), "Tomorrow");
    assert.strictEqual(N.dayTitle("2026-12-22", "2026-12-23"), "Yesterday");
    assert.strictEqual(N.dayTitle("2026-12-26", "2026-12-23"), "Sat, Dec 26");
    assert.strictEqual(N.dayTitle("2027-01-05", "2026-12-23"), "Tue, Jan 5");
});

test("pickDay: tap a day to pick it, tap it again (or today) to go back to Up Next", () => {
    assert.strictEqual(N.pickDay("", "2026-12-26", "2026-12-23"), "2026-12-26");
    assert.strictEqual(N.pickDay("2026-12-26", "2026-12-26", "2026-12-23"), "");
    assert.strictEqual(N.pickDay("2026-12-26", "2026-12-28", "2026-12-23"), "2026-12-28");
    assert.strictEqual(N.pickDay("2026-12-26", "2026-12-23", "2026-12-23"), "");
});

test("Home is compact: smaller than before and still roomy enough for three columns", () => {
    const h = N.viewSize("home");
    assert.ok(h.width <= 820 && h.width >= 760, "width " + h.width);
    // 34 px taller since its lifted cards (layout A, owner 2026-12-24)
    assert.ok(h.height <= 410 && h.height >= 350, "height " + h.height);
});

// ---- Fix (owner, 2026-12-23): the arrow opens and closes; no pinning --------------------------------
test("arrow: a tap while the buttons are out closes them, even with the cursor still near", () => {
    const t = N.arrowTap(true);
    assert.strictEqual(t.pinned, false);
    assert.strictEqual(t.held, true);
    assert.strictEqual(N.revealed(t.pinned, true, t.held), false);
});

test("arrow: a tap while they are closed (cursor on the arrow) opens them, never pinned", () => {
    const t = N.arrowTap(false);
    assert.strictEqual(t.pinned, false);
    assert.strictEqual(t.held, false);
    assert.strictEqual(N.revealed(t.pinned, true, t.held), true);
    assert.strictEqual(N.revealed(t.pinned, false, t.held), false, "leaving closes them");
});

test("held: once the cursor leaves, hover reveals again", () => {
    assert.strictEqual(N.revealed(false, true, false), true);
    assert.strictEqual(N.revealed(false, true), true);
});

// ---- The weather place, set from the dashboard (owner, 2026-12-23) ---------------------------------
test("cleanPlace trims, squeezes spaces and caps the length", () => {
    assert.strictEqual(N.cleanPlace("  Port   Harcourt ,  NG  "), "Port Harcourt , NG");
    assert.strictEqual(N.cleanPlace("   "), "");
    assert.strictEqual(N.cleanPlace(undefined), "");
    assert.strictEqual(N.cleanPlace("x".repeat(200)).length, 80);
});

test("cityLabel marks an automatic place as a guess", () => {
    assert.strictEqual(N.cityLabel("Kano", ""), "Kano (auto)");
    assert.strictEqual(N.cityLabel("Lagos", "Lagos"), "Lagos");
    assert.strictEqual(N.cityLabel("", ""), "");
    assert.strictEqual(N.cityLabel("", "6.5,3.3"), "6.5,3.3");
});

test("the pin icon exists", () => {
    assert.ok(N.ICONS.mapPin && N.ICONS.mapPin.length > 10);
});

// ---- C1: the Calendar card (owner, 2026-12-23) ----------------------------------------------------
test("Calendar is a card: its own size, name and icon, and its button turns into Home", () => {
    // Owner, 2026-12-23: the Calendar card is the size of Home, never bigger.
    assert.strictEqual(JSON.stringify(N.viewSize("calendar")), JSON.stringify(N.viewSize("home")));
    assert.strictEqual(N.viewMeta("calendar").name, "Calendar");
    assert.strictEqual(N.cardFor("calendar"), "calendar");
    assert.strictEqual(N.slotIcon("calendar", "calendar"), "home");
    assert.strictEqual(N.slotTarget("calendar", "home"), "calendar");
    assert.strictEqual(N.slotTarget("calendar", "calendar"), "home");
});

test("daySchedule lists every event of the day with its id and time range", () => {
    const ev = [];
    for (let i = 0; i < 6; i++) ev.push({ id: i + 1, date: "2026-12-26", time: "1" + i + ":00", endTime: "1" + i + ":30", text: "E" + i });
    ev.push({ id: 9, date: "2026-12-26", time: "", endTime: "", text: "Boxing day" });
    ev.push({ id: 10, date: "2026-12-26", time: "08:15", endTime: "", text: "Run" });
    const d = N.daySchedule(ev, "2026-12-26");
    assert.strictEqual(d.length, 8);
    assert.strictEqual(d[0].id, 9);
    assert.strictEqual(d[0].range, "All day");
    assert.strictEqual(d[1].range, "8:15 AM");
    assert.strictEqual(d[2].range, "10:00 AM – 10:30 AM");
    assert.strictEqual(d[2].title, "E0");
    assert.strictEqual(N.daySchedule([], "2026-12-26").length, 0);
});

// ---- Size from Settings > Island > Dashboard width (owner, 2026-12-23) ----------------------------
test("scaleFor: the default width keeps the approved size; the slider's ends shrink and grow it", () => {
    assert.strictEqual(N.scaleFor(1140), 1);
    assert.strictEqual(N.scaleFor(600), 0.75);
    assert.strictEqual(N.scaleFor(1400), 1.25);
    assert.ok(N.scaleFor(800) < N.scaleFor(1000) && N.scaleFor(1200) < N.scaleFor(1300));
    assert.strictEqual(N.scaleFor(100), 0.75);
    assert.strictEqual(N.scaleFor(5000), 1.25);
    assert.strictEqual(N.scaleFor(undefined), 1);
    assert.strictEqual(N.scaleFor("abc"), 1);
});

test("viewSize scales every card together", () => {
    const h = N.viewSize("home", 1.25), c = N.viewSize("calendar", 1.25), s1 = N.viewSize("stats", 1);
    // only the content scales; rosa's 44 px of page margins stay (owner's find, 2026-12-24)
    assert.strictEqual(h.width, Math.round(756 * 1.25 + 44));
    assert.strictEqual(h.height, Math.round(358 * 1.25 + 44));
    assert.ok(N.viewSize("home", 0.77).height - 44 >= Math.floor(358 * 0.77));
    assert.strictEqual(JSON.stringify(c), JSON.stringify(h));
    assert.strictEqual(N.viewSize("stats", 0.75).width, Math.round((s1.width - 44) * 0.75 + 44));
    assert.strictEqual(JSON.stringify(N.viewSize("home")), JSON.stringify(N.viewSize("home", 1)));
});

// ---- Online Accounts: a synced event keeps its calendar's colour (owner, 2026-12-23) ---------------
test("events from Online Accounts keep their calendar's colour everywhere", () => {
    const ev = [{ id: "g:1", date: "2026-12-26", time: "09:00", endTime: "", text: "Google thing", colour: "#33b679" },
                { id: 5, date: "2026-12-26", time: "10:00", endTime: "", text: "Local thing" }];
    assert.strictEqual(N.dayEvents(ev, "2026-12-26")[0].colour, "#33b679");
    assert.strictEqual(N.daySchedule(ev, "2026-12-26")[0].colour, "#33b679");
    assert.strictEqual(N.upNext(ev, "2026-12-26", 0)[0].colour, "#33b679");
    assert.ok(N.dayEvents(ev, "2026-12-26")[1].colour.startsWith("#"), "a local event still gets a colour");
});

// ---- C2/C4: the add / edit form (owner, 2026-12-23) -----------------------------------------------
test("parseTime reads the ways people type a time", () => {
    const cases = { "9": "09:00", "09": "09:00", "930": "09:30", "9:30": "09:30", "9.30": "09:30", "21:05": "21:05",
                    "9pm": "21:00", "9:30 PM": "21:30", "12am": "00:00", "12pm": "12:00", "0": "00:00", " 7:5 ": "" };
    for (const [t, want] of Object.entries(cases)) assert.strictEqual(N.parseTime(t), want, JSON.stringify(t));
    for (const bad of ["", "25", "9:60", "13pm", "abc", "12345", undefined]) assert.strictEqual(N.parseTime(bad), "", String(bad));
});

test("reminder choices and labels", () => {
    assert.strictEqual(JSON.stringify(N.REMIND_CHOICES), JSON.stringify([-1, 0, 5, 15, 30, 60]));
    assert.strictEqual(N.remindLabel(-1), "None");
    assert.strictEqual(N.remindLabel(0), "At time");
    assert.strictEqual(N.remindLabel(15), "15 min");
    assert.strictEqual(N.remindLabel(60), "1 hour");
    assert.strictEqual(N.remindLabel(1440), "1 day");
});

test("formError says what is missing, or nothing", () => {
    const ok = { title: "Gym", allDay: false, time: "9", endTime: "" };
    assert.strictEqual(N.formError(ok), "");
    assert.strictEqual(N.formError(Object.assign({}, ok, { title: " " })), "Add a title");
    assert.strictEqual(N.formError(Object.assign({}, ok, { time: "" })), "Add a start time");
    assert.strictEqual(N.formError(Object.assign({}, ok, { time: "99" })), "Start time? (like 9:30 or 2pm)");
    assert.strictEqual(N.formError(Object.assign({}, ok, { endTime: "x" })), "End time? (like 10:30 or 3pm)");
    assert.strictEqual(N.formError(Object.assign({}, ok, { allDay: true, time: "" })), "");
});

test("canEdit: own events always; synced ones when writable and not repeating", () => {
    assert.strictEqual(N.canEdit({ id: 3 }), true);
    assert.strictEqual(N.canEdit({ id: "c:u:d", calendarUid: "c", writable: true, recurring: false }), true);
    assert.strictEqual(N.canEdit({ id: "c:u:d", calendarUid: "c", writable: false, recurring: false }), false);
    assert.strictEqual(N.canEdit({ id: "c:u:d", calendarUid: "c", writable: true, recurring: true }), false);
});

test("withLink keeps a meeting link when a title is edited", () => {
    assert.strictEqual(N.withLink("Standup", "https://meet.google.com/a"), "Standup https://meet.google.com/a");
    assert.strictEqual(N.withLink("Standup", ""), "Standup");
    assert.strictEqual(N.withLink("Call https://x.io/1", "https://x.io/1"), "Call https://x.io/1");
});

test("daySchedule carries what the edit form needs", () => {
    const ev = [{ id: 4, date: "2026-12-26", time: "09:30", endTime: "10:00", text: "Gym https://meet.google.com/a", remind: 15 },
                { id: "c:u:2026-12-26", date: "2026-12-26", time: "11:00", endTime: "", text: "Synced", calendarUid: "c", uid: "u", writable: true, recurring: true, remind: -1, colour: "#33b679" }];
    const d = N.daySchedule(ev, "2026-12-26");
    assert.strictEqual(d[0].time, "09:30");
    assert.strictEqual(d[0].endTime, "10:00");
    assert.strictEqual(d[0].remind, 15);
    assert.strictEqual(d[0].editable, true);
    assert.strictEqual(d[0].calendarUid, "");
    assert.strictEqual(d[1].editable, false);
    assert.strictEqual(d[1].uid, "u");
    assert.strictEqual(d[1].calendarUid, "c");
});

// ---- Weather on the Calendar card (owner, 2026-12-23) ----------------------------------------------
const FC = [{ date: "2026-12-23", code: 0, tempMax: 31.4, tempMin: 16.2 }, { date: "2026-12-24", code: 61, tempMax: 28, tempMin: 19 }];

test("dayWeather finds the picked day's forecast, or nothing", () => {
    const w = N.dayWeather(FC, "2026-12-24");
    assert.strictEqual(w.code, 61);
    assert.strictEqual(w.hi, 28);
    assert.strictEqual(w.lo, 19);
    assert.strictEqual(N.dayWeather(FC, "2026-12-30"), null);
    assert.strictEqual(N.dayWeather(undefined, "2026-12-24"), null);
    assert.strictEqual(N.dayWeather([{ date: "2026-12-24" }], "2026-12-24"), null);
});

test("forecastMap gives each forecast day its code, for the month grid", () => {
    const m = N.forecastMap(FC);
    assert.strictEqual(m["2026-12-23"], 0);
    assert.strictEqual(m["2026-12-24"], 61);
    assert.strictEqual(m["2026-12-25"], undefined);
    assert.strictEqual(JSON.stringify(N.forecastMap(null)), "{}");
});

test("dayWeatherLine reads like the reference", () => {
    assert.strictEqual(N.dayWeatherLine(N.dayWeather(FC, "2026-12-23"), "Clear sky"), "31° / 16° · Clear sky");
    assert.strictEqual(N.dayWeatherLine(N.dayWeather(FC, "2026-12-23"), ""), "31° / 16°");
    assert.strictEqual(N.dayWeatherLine(null, "x"), "");
});

test("dayTemp: today shows the temperature now (like Home), other days their high", () => {
    const w = N.dayWeather(FC, "2026-12-23");
    assert.strictEqual(N.dayTemp(w, true, 27.6, true), "28°");
    assert.strictEqual(N.dayTemp(w, false, 27.6, true), "31°");
    assert.strictEqual(N.dayTemp(w, true, 27.6, false), "31°", "no current reading: the high");
    assert.strictEqual(N.dayTemp(null, true, 27.6, true), "");
});

// Owner's find (2026-12-23): today on the Calendar card showed the day's summary while Home showed now.
test("dayLook: today matches Home (the reading now); other days their forecast", () => {
    const now = { available: true, weatherCode: 2, isDay: false, description: "Partly cloudy" };
    const rainDay = { code: 61, hi: 28, lo: 19 };
    const cond = c => ({ 61: "Light rain", 2: "Partly cloudy" })[c] || "";
    const today = N.dayLook(rainDay, true, now, cond);
    assert.strictEqual(today.code, 2);
    assert.strictEqual(today.isDay, false);
    assert.strictEqual(today.condition, "Partly cloudy");
    const other = N.dayLook(rainDay, false, now, cond);
    assert.strictEqual(other.code, 61);
    assert.strictEqual(other.isDay, true);
    assert.strictEqual(other.condition, "Light rain");
    const offline = N.dayLook(rainDay, true, { available: false }, cond);
    assert.strictEqual(offline.code, 61, "no reading now: the forecast");
    assert.strictEqual(N.dayLook(null, true, now, cond), null);
});

// ---- The day tile on the Calendar card (owner's reference, 2026-12-23) -----------------------------
test("dayTile names the picked day like the reference", () => {
    const t = N.dayTile("2026-10-12");
    assert.strictEqual(t.month, "October");
    assert.strictEqual(t.year, "2026");
    assert.strictEqual(t.day, "12");
    assert.strictEqual(t.weekday, "Monday");
    assert.strictEqual(N.dayTile("2027-01-03").day, "3");
    assert.strictEqual(N.dayTile("2026-12-23").weekday, "Wednesday");
    assert.strictEqual(N.dayTile("nope"), null);
});

test("daySchedule uses that day's instance of a repeating event and says it repeats", () => {
    const ev = [{ id: 8, date: "2026-12-16", repeat: "weekly", time: "09:00", endTime: "", text: "Gym", remind: 5 },
                { id: 8, date: "2026-12-23", repeat: "weekly", time: "09:00", endTime: "", text: "Gym", remind: 5, seriesDate: "2026-12-16" }];
    const d = N.daySchedule(ev, "2026-12-23");
    assert.strictEqual(d.length, 1);
    assert.strictEqual(d[0].date, "2026-12-23");
    assert.strictEqual(d[0].repeat, "weekly");
    assert.strictEqual(d[0].editable, true);
});

test("Home in the island's one design: six lifted cards that fit", () => {
    assert.strictEqual(N.liftView("home"), true);
    assert.strictEqual(N.liftView("widgets"), true);
    assert.strictEqual(N.liftView("stats"), true);       // redesigned (layout A, 2026-12-25)
    assert.strictEqual(N.liftView("calendar"), true);    // redesigned (layout B, 2026-12-25)
    assert.strictEqual(N.liftView("music"), false);
    assert.strictEqual(N.liftView(undefined), false);
    assert.strictEqual(N.FRAME_NUDGE, 6);   // 22 px above and below the page, as at the sides
    // the body below the top row holds the music card, a gap and the month card with its six rows
    const body = N.viewSize("home").height - 44 - N.HEADER - 14;
    const month = body - N.HOME_ROWS.top - N.CARD_GAP - 2 * N.CARD_PAD;
    assert.ok(month >= 24 + 6 + 18 + 6 * N.HOME_ROWS.cell, "month grid fits: " + month);
    // the three columns and two gaps fit in the width, leaving the right column room
    const right = 800 - 44 - N.HOME_COLS.left - N.HOME_COLS.middle - 2 * N.CARD_GAP;
    assert.ok(right - 2 * N.CARD_PAD >= 190, "right column " + right);
});

test("the Calendar card's three lifted cards fit", () => {
    const body = N.viewSize("calendar").height - 44 - N.HEADER - 14;
    // the month: title, day names and six rows of 34
    assert.ok(body - 2 * N.CARD_PAD >= 24 + 6 + 20 + 6 * 34, "month " + body);
    // the plan under the date card keeps room for its title, count and two events
    const plan = body - N.CAL_CARDS.tile - N.CARD_GAP - 2 * N.CARD_PAD;
    assert.ok(plan >= 24 + 16 + 12 + 2 * 40, "plan " + plan);
    // the right column keeps room for the date tile and the weather beside it
    assert.ok(800 - 44 - N.CAL_CARDS.month - N.CARD_GAP - 2 * N.CARD_PAD >= 96 + 180);
});
