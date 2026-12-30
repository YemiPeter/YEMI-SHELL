// What is asked of the screen's brightness and what it answers (services/brightness.js).
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const L = {};
vm.runInNewContext(fs.readFileSync(path.join(__dirname, "../../services/brightness.js"), "utf8").replace(".pragma library", "") + "\nthis.L={asked,heard};", L);
const { asked, heard } = L.L;

test("whole percents, never dark, never over", () => {
    assert.strictEqual(asked(0.4267), 0.43); assert.strictEqual(asked(0), 0.01); assert.strictEqual(asked(-1), 0.01);
    assert.strictEqual(asked(7), 1); assert.strictEqual(asked(NaN), 0.01);
});
test("the screen's own rounding is the same level", () => {
    for (const max of [96, 255, 1515]) for (let p = 1; p <= 100; p++)
        for (const raw of [Math.floor(p * max / 100), Math.round(p * max / 100)]) assert.strictEqual(heard(raw, max, p / 100), p / 100, p + " % of " + max);
});
test("another level is news, and so is every level when nothing was asked", () => {
    assert.strictEqual(heard(48, 96, 0.43), 0.5); assert.strictEqual(heard(43, 96, 0.43), 43 / 96);
    assert.strictEqual(heard(48, 96, -1), 0.5); assert.strictEqual(heard(0, 96, -1), 0); assert.strictEqual(heard(5, 0, -1), 0); assert.strictEqual(heard(200, 96, -1), 1);
});
