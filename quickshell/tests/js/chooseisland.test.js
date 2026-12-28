// Settings → Dynamic Island, card 2 "Choose your island" (qi/yemi/settingspages/chooseisland.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/settingspages/chooseisland.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.K={SHAPES,shape,RESTING,resting,presetFor,OPENS,opensOn,MATERIALS,material,WIDTH,HEIGHT,showOtherScreens};", C);
const K = C.K;
const J = v => JSON.parse(JSON.stringify(v));
const cfg = fs.readFileSync(path.join(__dirname, "../../qi/rosa/services/IslandConfig.qml"), "utf8");
const values = name => JSON.parse(new RegExp(name + ': \\{[^}]*"values": (\\[[^\\]]*\\])').exec(cfg)[1]);

test("the shapes are rosa's two, Capsule first", () => {
    assert.deepStrictEqual(J(K.SHAPES.map(s => s.key)), values("surfaceMode"));
    assert.strictEqual(K.SHAPES[0].label, "Capsule");
    assert.strictEqual(K.shape("notch"), "notch");
    assert.strictEqual(K.shape(undefined), "island");
});

test("resting look: Clean is droppy, Glow is classic, custom stays custom", () => {
    assert.strictEqual(K.resting("droppy"), "clean");
    assert.strictEqual(K.resting("classic"), "glow");
    assert.strictEqual(K.resting("custom"), "glow");
    assert.strictEqual(K.presetFor("clean", "custom"), "droppy");
    assert.strictEqual(K.presetFor("glow", "droppy"), "classic");
    assert.strictEqual(K.presetFor("glow", "custom"), "custom");
    for (const p of ["droppy", "classic", "custom"]) assert.ok(values("interactionPreset").includes(p));
});

test("materials are rosa's, Fade first, glass not ready", () => {
    assert.deepStrictEqual(J(K.MATERIALS.map(m => m.key).sort()), values("shelfMaterial").sort());
    assert.strictEqual(K.MATERIALS[0].label, "Fade");
    assert.strictEqual(K.MATERIALS.find(m => m.key === "glass").ready, false);
    assert.strictEqual(K.material("nonsense"), "dynamic");
});

test("open size limits match rosa's; other screens only with two or more", () => {
    assert.ok(cfg.includes('shelfWidth: {"type": "int", "min": ' + K.WIDTH.from + ', "max": ' + K.WIDTH.to));
    assert.ok(cfg.includes('shelfHeight: {"type": "int", "min": ' + K.HEIGHT.from + ', "max": ' + K.HEIGHT.to));
    assert.strictEqual(K.showOtherScreens(1), false);
    assert.strictEqual(K.showOtherScreens(2), true);
});

test("opens on: Hover is shelfOpenOnHover true, Click (the default) false", () => {
    assert.deepStrictEqual(J(K.OPENS.map(o => o.key)), ["hover", "click"]);
    assert.strictEqual(K.opensOn(true), "hover");
    assert.strictEqual(K.opensOn(false), "click");
    assert.strictEqual(K.opensOn(undefined), "click");
    assert.ok(cfg.includes('shelfOpenOnHover: {"type": "bool", "def": false}'), "off by default");
});
