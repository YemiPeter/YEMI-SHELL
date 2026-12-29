// The Mac style's bar: its size and what its button shows (qi/yemi/bar/bar.js; docs/BAR.md).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path"), fs = require("node:fs");
const { load } = require("./load.js");
const B = load("bar.js", path.resolve(__dirname, "../../qi/yemi/bar"));

test("the size the owner drew: 8 from the top, 36 high, 44 kept free, and a centre line for the island", () => {
    assert.deepStrictEqual([B.TOP, B.HEIGHT, B.SIDE, B.GAP, B.ZONE], [8, 36, 12, 8, 44]);
    assert.strictEqual(B.LINE / 2, B.TOP + B.HEIGHT / 2);
});
test("a connected cable or phone wins over Wi-Fi", () => {
    assert.strictEqual(B.link(true, true, true, 3).kind, "cable");
    assert.strictEqual(B.link(true, false, false, 0).crossed, false);
});
test("Wi-Fi: its lit parts when connected, none when not, crossed out when off", () => {
    const k = (on, c, n) => { const x = B.link(false, on, c, n); return [x.kind, x.bars, x.crossed]; };
    assert.deepStrictEqual(k(true, true, 3), ["wifi", 3, false]);
    assert.deepStrictEqual(k(true, true, 0), ["wifi", 1, false]);        // connected is never drawn as not connected
    assert.deepStrictEqual(k(true, false, 3), ["wifi", 0, false]);
    assert.deepStrictEqual(k(false, true, 3), ["wifi", 0, true]);
});
test("the signal's parts, and a signal that wavers round a limit does not make them bounce", () => {
    assert.deepStrictEqual([0, 1, 29, 30, 59, 60, 100].map(p => B.parts(p, 0)), [0, 1, 1, 2, 2, 3, 3]);
    let now = 3; const seen = [58, 62, 56, 61, 55].map(p => now = B.parts(p, now)); assert.deepStrictEqual(seen, [3, 3, 3, 3, 3]);
    now = 2; assert.deepStrictEqual([60, 64, 65, 60, 54].map(p => now = B.parts(p, now)), [2, 2, 3, 3, 2]);
    assert.deepStrictEqual([B.parts(20, 3), B.parts(90, 1), B.parts(0, 1)], [1, 3, 0]);      // a big change goes all the way at once
});
test("the Wi-Fi icon's three parts stay in their box and do not touch", () => {
    const y = i => B.band(i).replace(/A\S+ \S+ 0 0 [01] /g, "L").match(/-?[\d.]+ -?[\d.]+/g).map(p => p.split(" ").map(Number));
    for (const i of [0, 1, 2]) for (const [px, py] of y(i)) assert.ok(px >= 0 && px <= 24 && py <= 21, i + ": " + px + "," + py);
    for (const i of [1, 2]) assert.ok(B.RINGS[i][0] - B.RINGS[i - 1][1] > 2);
    assert.ok(B.FOOT - B.RINGS[2][1] > 2);
});
test("Bluetooth: crossed out when off, faint with nothing connected, else the device itself", () => {
    const k = (on, i) => { const x = B.blue(on, i); return [x.kind, x.crossed, x.faint]; };
    assert.deepStrictEqual(k(false, "buds"), ["bluetooth", true, true]);
    assert.deepStrictEqual(k(true, ""), ["bluetooth", false, true]);
    assert.deepStrictEqual(k(true, "buds"), ["buds", false, false]);
});
test("the battery picture is never empty and never overflows", () => {
    assert.deepStrictEqual([0, 50, 100, 130].map(p => B.charge(p, 20)), [2, 10, 20, 20]);
});
test("dark text gets a light pill, light text a dark one", () => {
    assert.strictEqual(B.dark({ r: 0.09, g: 0.09, b: 0.1 }), true);
    assert.strictEqual(B.dark({ r: 0.98, g: 0.98, b: 0.98 }), false);
    assert.strictEqual(B.dark({ r: 0.45, g: 0.83, b: 0.99 }), false);
});
test("the button's colours: a pill or only the icons, and the drawer's own while it is open", () => {
    const lk = { stage: "stage", text: "text", accent: "accent", accentInk: "ink" }, light = { r: .98, g: .98, b: .98 }, dark = { r: .09, g: .09, b: .1 };
    const p = (...a) => { const x = B.paint(...a, lk); return [x.back, x.ink]; };
    assert.deepStrictEqual(p(false, true, "auto", dark), ["stage", "text"]);         // on its own pill it does not need the wallpaper's colour
    assert.deepStrictEqual(p(false, false, "auto", dark), ["transparent", dark]);
    assert.deepStrictEqual(p(true, true, "auto", dark), ["stage", "text"]);         // one piece with its drawer
    assert.deepStrictEqual(p(true, false, "dark", dark), ["stage", "text"]);
    assert.deepStrictEqual(p(false, true, "light", light), ["stage", "text"]);
    assert.deepStrictEqual(p(false, true, "dark", dark), ["#f3f4f6", dark]);
    assert.deepStrictEqual(p(false, true, "custom", light), ["stage", light]);
});
test("plugged in: the owner's own green, a darker one under dark text, and a bolt that can be read on both", () => {
    const own = fs.readFileSync(path.resolve(__dirname, "../../modules/bar/components/Battery.qml"), "utf8").match(/chargingColor: "(#[0-9a-f]{6})"/)[1];
    const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
    const lin = v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    const light = h => { const c = rgb(h); return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b); };
    const contrast = (a, b) => { const [x, y] = [light(a), light(b)].sort((m, n) => n - m); return (x + 0.05) / (y + 0.05); };
    const onDark = B.green(rgb("#e8e8ec")), onLight = B.green(rgb("#17171a"));
    assert.strictEqual(onDark, own);
    assert.ok(contrast(onDark, "#141a16") > 4.5 && contrast(onLight, "#f3f4f6") > 4.5);
    assert.deepStrictEqual([onDark, onLight].map(g => B.onIt(rgb(g))), ["#000000", "#ffffff"]);
});
test("the battery's colour: green plugged in, red when nearly empty, else the ink; the number can be read on all of them", () => {
    const rgb = h => ({ r: parseInt(h.slice(1, 3), 16) / 255, g: parseInt(h.slice(3, 5), 16) / 255, b: parseInt(h.slice(5, 7), 16) / 255 });
    const lin = v => v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4;
    const light = c => 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    const contrast = (a, b) => { const [x, y] = [light(a), light(b)].sort((m, n) => n - m); return (x + 0.05) / (y + 0.05); };
    for (const [ink, back] of [["#e8e8ec", "#17171a"], ["#17171a", "#f3f4f6"]]) {
        const i = rgb(ink), h = rgb(back), t = (p, on) => B.tone(p, on, i);
        assert.strictEqual(t(16, false), i); assert.notStrictEqual(t(15, false), i); assert.notStrictEqual(t(15, true), t(15, false)); assert.strictEqual(t(90, true), B.green(i));
        const faint = { r: i.r * .6 + h.r * .4, g: i.g * .6 + h.g * .4, b: i.b * .6 + h.b * .4 };        // the empty part (BarBattery.qml)
        for (const c of [i, rgb(t(10, false)), rgb(t(90, true)), faint]) assert.ok(contrast(c, h) > 4, ink + ": " + contrast(c, h));
    }
});
test("what is cut out of the icons is what lies behind them", () => {
    const light = { r: .98, g: .98, b: .98 }, dark = { r: .09, g: .09, b: .1 };
    assert.strictEqual(B.hole({ back: "stage", ink: light }, true, false), "stage");
    assert.strictEqual(B.hole({ back: "stage", ink: light }, false, true), "stage");
    assert.deepStrictEqual([light, dark].map(ink => B.hole({ back: "transparent", ink }, false, false)), ["#16171a", "#ffffff"]);
});
test("the button's words", () => {
    const wifi = { kind: "wifi", bars: 2, crossed: false }, cable = { kind: "cable", bars: 0, crossed: false }, on = { crossed: false }, off = { crossed: true };
    assert.strictEqual(B.words(wifi, "Home", on, "Buds Pro", 82), "Controls: Wi-Fi Home, Buds Pro connected, battery 82 percent");
    assert.strictEqual(B.words({ kind: "wifi", bars: 0, crossed: false }, "", on, "", -1), "Controls: Wi-Fi not connected, no Bluetooth device");
    assert.strictEqual(B.words({ kind: "wifi", bars: 0, crossed: true }, "", off, "", 5), "Controls: Wi-Fi off, Bluetooth off, battery 5 percent");
    assert.strictEqual(B.words(cable, "", null, "", 5, true), "Controls: Cable connected, battery 5 percent, charging");
});
