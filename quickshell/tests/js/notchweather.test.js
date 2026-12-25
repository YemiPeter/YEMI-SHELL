// The island's Weather page, layout C (qi/yemi/notchweather/notchweather.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchweather/notchweather.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.W={WIDTH,HEIGHT,MARGIN,GAP,NOW_W,TILE_W,CARD_H,TILE_H,WEEK_W,size,dewPoint,humidityLine,windWord,feelsWord,minutes,sunTile,weekRange,bar,dayName,hourName,rainy,streaks};", C);
const W = C.W;
const J = v => JSON.parse(JSON.stringify(v));

test("the three columns fill the island inside its margin", () => {
    assert.strictEqual(W.NOW_W + 2 * W.TILE_W + W.WEEK_W + 3 * W.GAP, W.WIDTH - W.MARGIN);
    assert.strictEqual(2 * W.TILE_H + W.GAP, W.CARD_H);
    assert.ok(W.WEEK_W >= 190, "week list too narrow " + W.WEEK_W);
    assert.deepStrictEqual(J(W.size(1)), { width: 800, height: 300 });
    assert.deepStrictEqual(J(W.size(0)), { width: 800, height: 300 });
});

test("dew point", () => {
    assert.strictEqual(W.dewPoint(27, 64), 20);
    assert.strictEqual(W.dewPoint(20, 100), 20);
    assert.strictEqual(W.dewPoint(10, 0), null);
    assert.strictEqual(W.humidityLine(27, 64), "Dew point 20°");
    assert.strictEqual(W.humidityLine(27, 0), "");
});

test("wind and feels-like words", () => {
    assert.strictEqual(W.windWord(0), "calm");
    assert.strictEqual(W.windWord(8), "light breeze");
    assert.strictEqual(W.windWord(12), "gentle breeze");
    assert.strictEqual(W.windWord(70), "gale");
    assert.strictEqual(W.feelsWord(29, 27), "Warmer than it reads");
    assert.strictEqual(W.feelsWord(25, 27.4), "Colder than it reads");
    assert.strictEqual(W.feelsWord(27.4, 27), "Same as it reads");
});

test("the sun tile: sunset while the sun is up, else sunrise", () => {
    assert.deepStrictEqual(J(W.sunTile("06:12", "18:47", 12 * 60)), { title: "Sunset", big: "18:47", line: "Sunrise 06:12" });
    assert.deepStrictEqual(J(W.sunTile("06:12", "18:47", 20 * 60)), { title: "Sunrise", big: "06:12", line: "Sunset 18:47" });
    assert.deepStrictEqual(J(W.sunTile("06:12", "18:47", 5 * 60)).title, "Sunrise");
    assert.strictEqual(W.sunTile("", "", 0).big, "—");
    assert.strictEqual(W.minutes("06:12"), 372);
});

test("the week's bars share one scale", () => {
    const days = [{ tempMin: 23, tempMax: 30 }, { tempMin: 21, tempMax: 25 }, { tempMin: 24, tempMax: 32 }];
    const r = W.weekRange(days);
    assert.deepStrictEqual(J(r), { lo: 21, hi: 32 });
    assert.deepStrictEqual(J(W.bar(r, 21, 32)), { from: 0, width: 1 });
    const b = W.bar(r, 24, 30);
    assert.ok(Math.abs(b.from - 3 / 11) < 1e-9 && Math.abs(b.width - 6 / 11) < 1e-9);
    assert.strictEqual(W.bar(r, 25, 25).width, 0.04);           // a flat day still shows a dot
    assert.deepStrictEqual(J(W.weekRange([])), { lo: 0, hi: 1 });
    assert.deepStrictEqual(J(W.weekRange([{ tempMin: 5, tempMax: 5 }])), { lo: 5, hi: 6 });
});

test("day and hour names", () => {
    assert.strictEqual(W.dayName("2026-12-25", 0), "Today");
    assert.strictEqual(W.dayName("2026-12-26", 1), "Sat");
    assert.strictEqual(W.dayName("2026-12-28", 3), "Mon");
    assert.strictEqual(W.dayName("bad", 2), "");
    assert.strictEqual(W.hourName("2026-12-25T14:00", 0), "Now");
    assert.strictEqual(W.hourName("2026-12-25T14:00", 1), "14");
});

test("rain on the sky card", () => {
    assert.strictEqual(W.rainy("rain"), true);
    assert.strictEqual(W.rainy("storm"), true);
    assert.strictEqual(W.rainy("fog"), false);
    assert.strictEqual(W.streaks(53), 14);
    assert.strictEqual(W.streaks(63), 26);
    assert.strictEqual(W.streaks(95), 40);
});
