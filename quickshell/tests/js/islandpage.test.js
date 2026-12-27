// Settings → Dynamic Island, the cards of 2026-12-27 (qi/yemi/settingspages/islandpage.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const root = path.join(__dirname, "../..");
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const box = {};
vm.runInNewContext(read("qi/yemi/settingspages/islandpage.js").replace(".pragma library", "") +
    "\nthis.P={GROUPS,events,eventOn,eventWrites,STAYS,stay,stayFor,MOTIONS,MINIMAL_OFF,motion,motionWrites,CARDS,CALL_PLACES,ALIGNS,WHERES};", box);
const P = box.P;
const conf = read("qi/rosa/services/IslandConfig.qml");
const def = k => { const m = new RegExp("\\b" + k + ":\\s*\\{\\s*\"?type\"?:\\s*\"(\\w+)\".*?\"?def\"?:\\s*(\"[^\"]*\"|\\w+)").exec(conf); return m && { type: m[1], def: JSON.parse(m[2]) }; };
const island = ["Island.qml", "IslandSources.qml"].map(f => read("qi/rosa/overlays/" + f)).join("\n") + read("qi/rosa/services/LickNotifications.qml");

test("every pop-up switch is a real setting the island asks about", () => {
    for (const e of P.events()) for (const k of e.keys) {
        assert.strictEqual(def(k)?.type, "bool", k);
        const ev = k.slice(3).toLowerCase();
        assert.ok(island.includes('.flash("' + ev + '"') || island.includes('IslandConfig.on("' + ev + '")'), ev + " is read by nothing");
    }
    const ids = P.events().map(e => e.id);
    assert.strictEqual(new Set(ids).size, ids.length);
});

test("a pop-up is on when one of its switches is, and a tap writes them all", () => {
    const done = P.events().find(e => e.id === "done"), rain = P.events().find(e => e.id === "weather");
    assert.strictEqual(P.eventOn(done, k => k === "srcFail", () => true), true);
    assert.strictEqual(P.eventOn(done, () => false, () => true), false);
    assert.deepStrictEqual(JSON.parse(JSON.stringify(P.eventWrites(done, false))), [["style", "srcDone", false], ["style", "srcFail", false]]);
    assert.strictEqual(P.eventOn(rain, () => true, () => false), false);
    assert.deepStrictEqual(JSON.parse(JSON.stringify(P.eventWrites(rain, true))), [["style", "srcWeather", true], ["pref", "weatherEnabled", true]]);
    assert.deepStrictEqual(JSON.parse(JSON.stringify(P.eventWrites(rain, false))), [["pref", "weatherEnabled", false]]);
});

test("how long: the island's own value is Normal, anything else goes to the nearest", () => {
    assert.strictEqual(P.stay(def("dwellMs").def), "normal");
    assert.strictEqual(P.stayFor("normal").wide, def("autoWideMs").def);
    assert.strictEqual(P.stay(12000), "long"); assert.strictEqual(P.stay(300), "short"); assert.strictEqual(P.stay(undefined), "normal");
});

test("animations: Full is how the island comes, each step turns more off, and a pick reads back", () => {
    const defaults = k => def(k).def;
    assert.strictEqual(P.motion(defaults), "full");
    let last = -1;
    for (const m of P.MOTIONS) {
        const box = {}; for (const [k, v] of P.motionWrites(m.key)) { assert.strictEqual(def(k)?.type, "bool", k); box[k] = v; }
        assert.strictEqual(P.motion(k => box[k]), m.key);
        const off = Object.values(box).filter(v => !v).length; assert.ok(off > last, m.key); last = off;
    }
    assert.strictEqual(P.motion(k => k === "jelly"), "");
});

test("cards, places and positions are real settings", () => {
    const flags = read("singletons/Flags.qml");
    for (const c of P.CARDS) assert.ok(flags.includes("property bool " + c.flag + ":"), c.flag);
    const has = (k, list) => { const line = new RegExp("\\b" + k + ":[^}]*\\}").exec(conf)[0]; for (const o of list) assert.ok(line.includes('"' + o.key + '"'), k + " " + o.key); };
    has("voiceLayout", P.CALL_PLACES); has("align", P.ALIGNS); has("where", P.WHERES);
});
