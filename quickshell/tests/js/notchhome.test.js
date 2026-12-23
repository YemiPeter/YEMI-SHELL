// Rosa's NotchBar-style Home (qi/yemi/notchhome/notchhome.js; docs/ISLAND-DASHBOARD.md).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchhome/notchhome.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={px,batteryLabel,ICONS,WIDTH,HEIGHT,HEADER,HIDDEN,HIDE_DELAY,STAGGER,revealed,shownAt,levelFor,sweepMs};", C);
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
