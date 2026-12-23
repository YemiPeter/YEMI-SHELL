// Rosa's NotchBar-style Home (qi/yemi/notchhome/notchhome.js; docs/ISLAND-DASHBOARD.md).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchhome/notchhome.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={px,batteryLabel,ICONS,WIDTH,HEIGHT,HEADER,HIDDEN,HIDE_DELAY,STAGGER,revealed,shownAt,levelFor,sweepMs,isoDate,monthTitle,shiftMonth,monthGrid,eventDays,trackTitle,trackArtist,WEEKDAYS};", C);
const N = C.N;

test("Home is 860 x 400 with a 30 px top row", () => {
    assert.strictEqual(N.WIDTH, 860);
    assert.strictEqual(N.HEIGHT, 400);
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

test("Settings and Stats hide behind the arrow, Settings nearest", () => {
    assert.strictEqual(JSON.stringify(N.HIDDEN), JSON.stringify(["settings", "stats"]));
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
