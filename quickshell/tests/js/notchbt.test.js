// The island's Bluetooth strip (qi/yemi/notchbt/notchbt.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchbt/notchbt.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.B={iconFor,info,parseParts,diff,stripWidth,pct,tone};", C);
const B = C.B;
const J = v => JSON.parse(JSON.stringify(v));

test("icons by device type", () => {
    assert.strictEqual(B.iconFor("audio-headset"), "󰋋");
    assert.strictEqual(B.iconFor("audio-headphones"), "󰋋");
    assert.strictEqual(B.iconFor("input-mouse"), "󰍽");
    assert.strictEqual(B.iconFor("input-keyboard"), "󰌌");
    assert.strictEqual(B.iconFor("audio-card"), "󰓃");
    assert.strictEqual(B.iconFor(""), "󰂯");
});

test("a device as the strip shows it", () => {
    const d = B.info("AA", "Sony Pulse Elite", "audio-headset", true, 0.82, []);
    assert.deepStrictEqual(J(d), { address: "AA", name: "Sony Pulse Elite", kind: "audio-headset", battery: 0.82, parts: [] });
    assert.strictEqual(B.info("BB", "", "", false, 0.5).battery, -1);
    assert.strictEqual(B.info("BB", "", "", false, 0.5).name, "BB");
    assert.deepStrictEqual(J(B.parseParts("L:0.82, R:0.79,Case:0.15")), [{ tag: "L", level: 0.82 }, { tag: "R", level: 0.79 }, { tag: "Case", level: 0.15 }]);
    assert.deepStrictEqual(J(B.parseParts("junk, X:")), []);
});

test("which devices came and went", () => {
    const a = { address: "A" }, b = { address: "B" }, c = { address: "C" };
    const d = B.diff([a, b], [b, c]);
    assert.deepStrictEqual(J(d.added).map(x => x.address), ["C"]);
    assert.deepStrictEqual(J(d.removed).map(x => x.address), ["A"]);
    assert.deepStrictEqual(J(B.diff([], [])), { added: [], removed: [] });
});

test("strip width and battery colours", () => {
    assert.strictEqual(B.stripWidth(B.info("A", "x", "", false, 0)), 236);
    assert.strictEqual(B.stripWidth(B.info("A", "x", "", true, 0.5)), 296);   // the battery pill's room
    assert.strictEqual(B.stripWidth(B.info("A", "x", "", true, 0.5, B.parseParts("L:1,R:1,Case:1"))), 444);
    assert.strictEqual(B.pct(0.824), "82%");
    assert.strictEqual(B.tone(0.15), "red");
    assert.strictEqual(B.tone(0.2), "amber");
    assert.strictEqual(B.tone(0.8), "cream");
});
