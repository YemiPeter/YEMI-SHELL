// Frosted glass presets (qi/yemi/frost.js): the owner's reference, light and dark, no lens.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/frost.js"), "utf8").replace(".pragma library", "");
const F = {};
vm.runInNewContext(src + "\nthis.value=value;this.tint=tint;this.LIGHT=LIGHT;this.DARK=DARK;", F);

test("no concave lens and no colour fringes, in both tones", () => {
    for (const dark of [false, true]) {
        assert.equal(F.value("magnifyGlassStrength", dark), 0);
        assert.equal(F.value("rgbDriftStrength", dark), 0);
    }
});

test("frosted: a softer blur than the liquid default (1) and a thin rim", () => {
    for (const dark of [false, true]) {
        assert.ok(F.value("blurRadius", dark) >= 5);
        assert.ok(F.value("highlightWidth", dark) <= 2 && F.value("highlightStrength", dark) > 0);
    }
});

test("light is a white frost, dark is tinted dark and more opaque", () => {
    assert.deepEqual({ ...F.tint(false, 0.16) }, { r: 1, g: 1, b: 1, a: 0.16 });
    assert.deepEqual({ ...F.tint(true, 0.42) }, { r: 0, g: 0, b: 0, a: 0.42 });
    assert.ok(F.value("tintAlpha", true) > F.value("tintAlpha", false));
    assert.ok(F.value("highlightStrength", false) > F.value("highlightStrength", true));
});

test("dials frost does not set fall through", () => {
    assert.equal(F.value("surfaceAlpha", false), undefined);
    assert.equal(F.value("nothing", true), undefined);
});
