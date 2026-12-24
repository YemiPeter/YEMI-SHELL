// The island's widget strip (qi/yemi/notchwidgets/notchwidgets.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchwidgets/notchwidgets.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.W={CATALOG,ORDER,DEFAULT,CARD_H,GAP,PAD,MAX_W,MIN_W,normalize,remove,add,move,available,rowWidth,viewWidth,layout,ADD_W,viewHeight,dropIndex,weekLine,monthShort,storageLine,pills,parseDf,mmss,devices,clipLine,squircle,CARD_R};", C);
const W = C.W;
const J = v => JSON.parse(JSON.stringify(v));

test("the saved list is made safe", () => {
    assert.deepStrictEqual(J(W.normalize(undefined)), J(W.DEFAULT));
    assert.deepStrictEqual(J(W.normalize("music")), J(W.DEFAULT));
    assert.deepStrictEqual(J(W.normalize([])), []);
    // what flags.json hands back is list-like, not always an Array
    assert.deepStrictEqual(J(W.normalize({ length: 2, 0: "notes", 1: "music" })), ["notes", "music"]);
    assert.deepStrictEqual(J(W.normalize(null)), J(W.DEFAULT));
    assert.deepStrictEqual(J(W.normalize({})), J(W.DEFAULT));
    assert.deepStrictEqual(J(W.normalize(["weather", "bogus", "weather", "music"])), ["weather", "music"]);
    // the default list is the one in the approved preview
    assert.deepStrictEqual(J(W.DEFAULT.slice(0, 4)), ["music", "weather", "calendar", "timer"]);
    // every card in the catalog is in ORDER and the other way round
    assert.deepStrictEqual(J(Object.keys(W.CATALOG).sort()), J(W.ORDER.slice().sort()));
});

test("remove, add and move", () => {
    assert.deepStrictEqual(J(W.remove(["music", "weather"], "music")), ["weather"]);
    assert.deepStrictEqual(J(W.add(["music"], "notes")), ["music", "notes"]);
    assert.deepStrictEqual(J(W.add(["music"], "notes", 0)), ["notes", "music"]);
    assert.deepStrictEqual(J(W.add(["music"], "music")), ["music"]);
    assert.deepStrictEqual(J(W.add(["music"], "bogus")), ["music"]);
    assert.deepStrictEqual(J(W.move(["a1", "music", "weather", "timer"], 0, 2)), ["weather", "timer", "music"]);
    assert.deepStrictEqual(J(W.move(["music", "weather", "timer"], 2, 0)), ["timer", "music", "weather"]);
    assert.deepStrictEqual(J(W.move(["music", "weather"], 0, 9)), ["weather", "music"]);
    assert.deepStrictEqual(J(W.move(["music", "weather"], 5, 0)), ["music", "weather"]);
});

test("Add widget offers what is not on the strip", () => {
    assert.deepStrictEqual(J(W.available(W.DEFAULT)), ["clipboard", "notes"]);
    assert.strictEqual(W.available([]).length, W.ORDER.length);
});

test("the island's size for the strip", () => {
    // the first four cards of the preview: 300 + 190 + 270 + 160 and three gaps
    assert.strictEqual(W.rowWidth(["music", "weather", "calendar", "timer"]), 920 + 3 * W.GAP);
    assert.strictEqual(W.viewWidth(["music", "weather", "calendar", "timer"]), 950 + 2 * W.PAD);
    assert.strictEqual(W.viewWidth(W.DEFAULT), W.MAX_W);     // more cards scroll
    assert.strictEqual(W.viewWidth(["timer"]), W.MIN_W);
    assert.strictEqual(W.viewWidth([]), W.MIN_W);
    assert.strictEqual(W.viewWidth(["music", "weather"], true), 300 + 190 + 2 * W.GAP + W.ADD_W + 2 * W.PAD);
});

test("what the strip shows while editing and adding", () => {
    const four = ["music", "weather", "calendar", "timer"];
    let l = W.layout(four, false, false);
    assert.deepStrictEqual(J(l.list), four);
    assert.strictEqual(l.addCard, false);
    l = W.layout(four, true, false);
    assert.strictEqual(l.addCard, true);
    assert.strictEqual(l.width, W.MAX_W);
    l = W.layout(four, false, true);
    assert.deepStrictEqual(J(l.list), ["storage", "awake", "camera", "devices", "clipboard", "notes"]);
    assert.strictEqual(l.addCard, false);
    // an empty strip offers Add widget; a full one never does
    assert.strictEqual(W.layout([], false, false).addCard, true);
    assert.strictEqual(W.layout(W.ORDER, true, false).addCard, false);
    assert.strictEqual(W.viewHeight(), W.CARD_H + 2 * W.PAD);
});

test("where a dragged card lands", () => {
    const l = ["music", "weather", "calendar"];   // 0..300, 310..500, 510..780
    assert.strictEqual(W.dropIndex(l, 10), 0);
    assert.strictEqual(W.dropIndex(l, 304), 0);
    assert.strictEqual(W.dropIndex(l, 306), 1);
    assert.strictEqual(W.dropIndex(l, 600), 2);
    assert.strictEqual(W.dropIndex(l, 5000), 2);
});

test("the calendar card's week line", () => {
    const w = W.weekLine(new Date(2026, 11, 24));
    assert.deepStrictEqual(J(w.map(d => d.day)), [22, 23, 24, 25, 26]);
    assert.deepStrictEqual(J(w.map(d => d.letter)), ["T", "W", "T", "F", "S"]);
    assert.deepStrictEqual(J(w.map(d => d.today)), [false, false, true, false, false]);
    // across a month end
    assert.deepStrictEqual(J(W.weekLine(new Date(2027, 0, 1)).map(d => d.day)), [30, 31, 1, 2, 3]);
    assert.strictEqual(W.monthShort(new Date(2026, 11, 24)), "Dec");
});

test("storage", () => {
    assert.deepStrictEqual(J(W.parseDf("     1B-blocks         Used\n512110190592 312000000000\n")), { total: 512110190592, used: 312000000000 });
    assert.strictEqual(W.parseDf(""), null);
    assert.strictEqual(W.parseDf("x\nabc def"), null);
    const s = W.storageLine(312e9, 512e9);
    assert.strictEqual(s.big, "312");
    assert.strictEqual(s.small, "of 512 GB");
    assert.strictEqual(W.storageLine(1.5e12, 2e12).small, "of 2.0 TB");
    assert.strictEqual(W.storageLine(1.5e12, 2e12).big, "1.5");
    assert.strictEqual(W.storageLine(1, 0).big, "--");
    assert.strictEqual(W.pills(0.61, 8), 5);
    assert.strictEqual(W.pills(0.01, 8), 1);
    assert.strictEqual(W.pills(0, 8), 0);
    assert.strictEqual(W.pills(3, 8), 8);
});

test("the timer's clock", () => {
    assert.strictEqual(W.mmss(1500), "25:00");
    assert.strictEqual(W.mmss(65.4), "01:05");
    assert.strictEqual(W.mmss(-3), "00:00");
});

test("the devices card leaves the laptop out and puts the lowest first", () => {
    const d = W.devices([
        { type: 2, percentage: 0.5, model: "Laptop" },
        { type: 6, percentage: 55, model: "Keyboard" },
        { type: 5, percentage: 0.18, model: "Mouse" },
        { type: 17, percentage: 0.82, model: "Buds" },
        { type: 5, percentage: NaN, model: "Broken" }
    ], 3);
    assert.deepStrictEqual(J(d.map(x => x.name)), ["Mouse", "Keyboard", "Buds"]);
    assert.strictEqual(d[1].level, 0.55);
    assert.strictEqual(W.devices([], 3).length, 0);
});

test("clipboard lines never show a secret", () => {
    assert.strictEqual(W.clipLine("  hello\n world ", "text"), "hello world");
    assert.strictEqual(W.clipLine("anything", "secret"), "••••••");
    assert.strictEqual(W.clipLine("Xk9#mP2$vL8@qR4!", "text"), "••••••");
    assert.strictEqual(W.clipLine("https://example.com/a?b=1&c=2x", "link"), "https://example.com/a?b=1&c=2x");
    assert.strictEqual(W.clipLine("git merge --ff-only main", "text"), "git merge --ff-only main");
});

test("the card's squircle outline", () => {
    const p = W.squircle(190, 150, 24);
    assert.ok(p.startsWith("M 30.72 0 L 159.28 0 C 185.68 0 190 4.32 190 30.72"), p);
    assert.ok(p.endsWith("Z"));
    // four corners, four edges
    assert.strictEqual((p.match(/ C /g) || []).length, 4);
    assert.strictEqual((p.match(/ L /g) || []).length, 4);
    // a corner never runs past the middle of a small card
    const q = W.squircle(40, 30, 24);
    assert.ok(q.startsWith("M 15 0 L 25 0"), q);
    assert.strictEqual(W.CARD_R, 24);
});
