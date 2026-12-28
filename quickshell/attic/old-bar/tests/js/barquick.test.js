// The bar's quick controls' words (qi/yemi/barquick/barquick.js; owner, 2026-12-28).
const test = require("node:test"), assert = require("node:assert"), fs = require("fs"), path = require("path"), vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/barquick/barquick.js"), "utf8").replace(".pragma library", "");
const C = {}; vm.runInNewContext(src + "\nthis.X={wifiText,bluetoothText,percent};", C);
const X = C.X;
test("Wi-Fi", () => {
    assert.strictEqual(X.wifiText(false, "Home"), "Off");
    assert.strictEqual(X.wifiText(true, ""), "Not connected");
    assert.strictEqual(X.wifiText(true, "Home"), "Home");
});
test("Bluetooth", () => {
    assert.strictEqual(X.bluetoothText(false, false, []), "No Bluetooth on this computer");
    assert.strictEqual(X.bluetoothText(true, false, ["Buds"]), "Off");
    assert.strictEqual(X.bluetoothText(true, true, []), "No device connected");
    assert.strictEqual(X.bluetoothText(true, true, ["Buds"]), "Buds");
    assert.strictEqual(X.bluetoothText(true, true, ["Buds", "", "Mouse", "Pad"]), "Buds and 2 more");
});
test("levels stay whole and between 0 and 100", () => {
    assert.deepStrictEqual([0.554, 1.3, -1, undefined].map(X.percent), [55, 100, 0, 0]);
});
