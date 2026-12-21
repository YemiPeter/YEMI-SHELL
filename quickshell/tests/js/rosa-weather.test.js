// rosa's island weather bridge (qi/rosa/services/WeatherCodes.js): Open-Meteo WMO codes become
// the wttr.in codes rosa's glyphs and rain/snow rules expect.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/rosa/services/WeatherCodes.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.wttr=wttr;this.isRain=isRain;this.isSnow=isSnow;this.glyph=glyph;this.soon=soon;", C);

test("clear, cloud, fog, rain, snow and storms map to rosa's kinds", () => {
    assert.equal(C.wttr(0), 113);
    assert.equal(C.wttr(3), 122);
    assert.equal(C.wttr(45), 248);
    for (const w of [51, 61, 63, 65, 80, 81, 82, 95]) assert.ok(C.isRain(C.wttr(w)), "rain " + w);
    for (const w of [71, 73, 75, 77, 85, 86]) assert.ok(C.isSnow(C.wttr(w)), "snow " + w);
    for (const w of [0, 1, 2, 3, 45, 48]) assert.ok(!C.isRain(C.wttr(w)) && !C.isSnow(C.wttr(w)), "dry " + w);
});

test("glyphs follow day and night for clear sky", () => {
    assert.notEqual(C.glyph(113, true), C.glyph(113, false));
});

test("soon: first wet hour within three hours, none when already wet", () => {
    const now = new Date("2026-12-21T10:30").getTime();
    const hourly = [
        { time: "2026-12-21T10:00", code: 1 },
        { time: "2026-12-21T12:00", code: 61 },
        { time: "2026-12-21T13:00", code: 71 },
    ];
    const s = C.soon(hourly, now, C.wttr(1));
    assert.equal(s.kind, "rain");
    assert.equal(s.at, new Date("2026-12-21T12:00").getTime());
    assert.equal(C.soon(hourly, now, C.wttr(61)).kind, "");
    assert.equal(C.soon([{ time: "2026-12-21T18:00", code: 61 }], now, 113).kind, "");
});
