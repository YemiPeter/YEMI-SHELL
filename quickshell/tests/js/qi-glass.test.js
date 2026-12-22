// Glass in the Mac style, done by Hyprland (qi/yemi/compositorglass.js): Frosted / Clear, the
// panels' opacity, the frost strength, and the Lua sent to `hyprctl eval`.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/compositorglass.js"), "utf8").replace(".pragma library", "");
const G = {};
vm.runInNewContext(src + "\nthis.G={NAMESPACES,normMode,clampOpacity,stepOpacity,clampFrost,ignoreAlpha,setKey,applyLua,offLua,fill,anchored};", G);
const C = G.G;

test("opacity: 0.10 to 1.00 on 0.05 steps; nonsense falls back to 0.45", () => {
    assert.strictEqual(C.clampOpacity(0.47), 0.45);
    assert.strictEqual(C.clampOpacity(0.48), 0.5);
    assert.strictEqual(C.clampOpacity(0), 0.1);
    assert.strictEqual(C.clampOpacity(3), 1);
    assert.strictEqual(C.clampOpacity("x"), 0.45);
    assert.strictEqual(C.clampOpacity(undefined), 0.45);
    assert.strictEqual(C.clampOpacity(null), 0.45);
});

test("opacity steps like the pill's buttons and stops at the ends", () => {
    assert.strictEqual(C.stepOpacity(0.45, 1), 0.5);
    assert.strictEqual(C.stepOpacity(0.45, -1), 0.4);
    assert.strictEqual(C.stepOpacity(1, 1), 1);
    assert.strictEqual(C.stepOpacity(0.1, -1), 0.1);
});

test("frost strength: whole numbers 1 to 20, default 8", () => {
    assert.strictEqual(C.clampFrost(10.4), 10);
    assert.strictEqual(C.clampFrost(0), 1);
    assert.strictEqual(C.clampFrost(99), 20);
    assert.strictEqual(C.clampFrost(undefined), 8);
});

test("mode: anything but clear is frosted", () => {
    assert.strictEqual(C.normMode("clear"), "clear");
    assert.strictEqual(C.normMode("frosted"), "frosted");
    assert.strictEqual(C.normMode("tinted"), "frosted");
});

test("blur skips the soft shadow: ignore_alpha is half the fill, 0.05 to 0.30", () => {
    assert.strictEqual(C.ignoreAlpha(0.45), 0.2);
    assert.strictEqual(C.ignoreAlpha(0.1), 0.05);
    assert.strictEqual(C.ignoreAlpha(1), 0.3);
    assert.ok(C.ignoreAlpha(0.45) < 0.45, "the body itself is always blurred");
});

test("at most 7 rule sets exist, whatever the slider does", () => {
    const keys = new Set();
    for (let o = 0; o <= 1.2; o += 0.01) { keys.add(C.setKey("frosted", o)); keys.add(C.setKey("clear", o)); }
    assert.ok(keys.size <= 7, "got " + keys.size);
    assert.ok(keys.has("clear"));
});

test("frosted: a blur rule for every Quickintosh layer, anchored, and the frost size", () => {
    const lua = C.applyLua("frosted", 0.45, 10, false, 1);
    for (const ns of C.NAMESPACES) assert.ok(lua.includes('namespace = "' + C.anchored(ns) + '"'), ns);
    assert.strictEqual((lua.match(/hl\.layer_rule\(/g) || []).length, C.NAMESPACES.length);
    assert.ok(!lua.includes("blur = false"));
    assert.ok(lua.includes("ignore_alpha = 0.20"));
    assert.ok(lua.includes("size = 10"));
    assert.ok(C.anchored("quickshell") === "^(quickshell)$", "the menu bar rule must not catch quickshell:dock");
});

test("clear: nothing left to blur on every layer (beats the static rules) and the owner's size back", () => {
    const lua = C.applyLua("clear", 0.45, 10, false, 1);
    assert.strictEqual((lua.match(/blur = false/g) || []).length, C.NAMESPACES.length);
    // blur = false loses to a static blur rule; ignore_alpha 0.99 wins (checked live)
    assert.strictEqual((lua.match(/ignore_alpha = 0\.99/g) || []).length, C.NAMESPACES.length);
    assert.ok(!lua.includes("blur = true"));
    assert.ok(!lua.includes("size = 10"));
    assert.ok(lua.includes("size = _G.yemi_qi_blur_size"));
});

test("switching looks enables the cached set and disables the others", () => {
    const lua = C.applyLua("frosted", 0.45, 8, false, 1);
    assert.ok(lua.includes('local sets, want = _G.yemi_qi_glass, "frosted-20"'));
    assert.ok(lua.includes("if k ~= want then"));
    assert.ok(lua.includes("if sets[want] then"));
});

test("fresh start forgets old sets and the saved size first", () => {
    const lua = C.applyLua("frosted", 0.45, 8, true, 7);
    const forget = lua.indexOf("_G.yemi_qi_glass = nil");
    assert.ok(forget >= 0 && forget < lua.indexOf("hl.layer_rule("));
    assert.ok(lua.indexOf("_G.yemi_qi_blur_size = nil") < lua.indexOf("hl.get_config"));
    assert.ok(lua.includes("-7\""), "names carry the stamp");
    assert.ok(!C.applyLua("frosted", 0.45, 8, false, 7).includes("_G.yemi_qi_glass = nil"));
});

test("off switches every set off and gives the blur size back", () => {
    const lua = C.offLua();
    assert.ok(lua.includes("set_enabled(false)"));
    assert.ok(lua.includes("size = _G.yemi_qi_blur_size"));
    assert.ok(!lua.includes("set_enabled(true)"));
});

test("fill: black in dark, white in light, at the clamped opacity", () => {
    assert.strictEqual(JSON.stringify(C.fill(0.45, false)), JSON.stringify({ r: 0, g: 0, b: 0, a: 0.45 }));
    assert.strictEqual(JSON.stringify(C.fill(2, true)), JSON.stringify({ r: 1, g: 1, b: 1, a: 1 }));
});
