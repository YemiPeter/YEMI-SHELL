// The light round the closed island's edge: which messages light it, and when the island counts as back in its own shape.
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), vm = require("vm"), path = require("path");
const L = {}; vm.createContext(L);
vm.runInContext(fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchlining/lining.js"), "utf8").replace(/^\.pragma.*$/m, ""), L);

test("messages, a wallpaper, the battery and music light it", () => {
    for (const k of ["notif", "wall", "power", "low", "music", "done", "fail", "bt", "net", "weather"]) assert.equal(L.earns(k), true, k);
});
test("what you change many times in a row does not", () => {
    for (const k of ["osd", "caps", "keys", "desk", "", undefined]) assert.equal(L.earns(k), false, String(k));
});
test("only on the island's own shape, half a pixel either way", () => {
    const z = { w: 356, h: 36 };
    assert.equal(L.home(356, 36, z), true); assert.equal(L.home(355.5, 36.5, z), true);
    assert.equal(L.home(357, 36, z), false); assert.equal(L.home(356, 37, z), false); assert.equal(L.home(355, 36, z), false); assert.equal(L.home(356, 35, z), false); assert.equal(L.home(356, 36, null), false);
});
test("one lap is about two and a half seconds, after the island stood still", () => { assert.ok(L.LAP >= 2000 && L.LAP <= 3500); assert.ok(L.SETTLE >= 100 && L.SETTLE <= 500) });
