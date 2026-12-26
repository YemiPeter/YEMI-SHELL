// The island edit key's table (qi/yemi/notchdesign/carddesigns.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.join(__dirname, "../..");
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const box = {};
vm.runInNewContext(read("qi/yemi/notchdesign/carddesigns.js").replace(".pragma library", "") + "\nthis.D={CARDS,cardFor,current};", box);
const D = box.D;
const listIn = (file, name) => JSON.parse(new RegExp("var " + name + " = (\\[[^\\]]*\\])").exec(read(file))[1]);

const OWN = {   // the list each card itself accepts
    notifications: ["qi/yemi/notchnotif/notchnotif.js", "LOOKS"], tray: ["qi/yemi/notchtray/notchtray.js", "LOOKS"],
    clipboard: ["qi/yemi/notchclip/notchclip.js", "LOOKS"], ai: ["qi/yemi/notchai/notchai.js", "LOOKS"],
    sound: ["qi/yemi/notchsound/notchsound.js", "LOOKS"], live: ["qi/yemi/notchlive/notchlive.js", "LOOKS"],
    awake: ["qi/yemi/notchawake/notchawake.js", "LOOKS"],
    display: ["qi/yemi/notchcontrols/notchcontrols.js", "DISPLAY_LOOKS"], volume: ["qi/yemi/notchcontrols/notchcontrols.js", "VOLUME_LOOKS"],
    wifi: ["qi/yemi/notchnet/notchnet.js", "WIFI_LOOKS"], bluetooth: ["qi/yemi/notchnet/notchnet.js", "BT_LOOKS"]
};

test("every card offers exactly the designs it was built with", () => {
    assert.deepStrictEqual(Array.from(D.CARDS, c => c.card).sort(), Object.keys(OWN).sort());
    for (const c of D.CARDS)
        assert.deepStrictEqual(Array.from(c.designs, d => d[0]).sort(), listIn(...OWN[c.card]).sort(), c.card);
});

test("the first design is the setting's default", () => {
    const flags = read("singletons/Flags.qml");
    for (const c of D.CARDS)
        assert.strictEqual(new RegExp("property string " + c.flag + ': "(\\w+)"').exec(flags)[1], c.designs[0][0], c.flag);
});

test("the open page finds its card", () => {
    assert.strictEqual(D.cardFor(6, "").card, "tray");
    assert.strictEqual(D.cardFor(13, "wifi").card, "wifi");
    assert.strictEqual(D.cardFor(13, "volume").card, "volume");
    for (const [p, k] of [[0, ""], [1, ""], [3, ""], [5, ""], [8, ""], [14, ""], [13, "power"]]) assert.strictEqual(D.cardFor(p, k), null);
});

test("an unknown saved design falls back to the default", () => {
    const wifi = D.cardFor(13, "wifi");
    assert.strictEqual(D.current(wifi, "glow"), "glow");
    assert.strictEqual(D.current(wifi, "nope"), "radar");
    assert.strictEqual(D.current(null, "x"), "");
});
