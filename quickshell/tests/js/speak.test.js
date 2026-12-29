// What the bar's controls button says when something changes (qi/yemi/bar/speak.js; docs/BAR.md, step 2).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const S = load("speak.js", path.resolve(__dirname, "../../qi/yemi/bar"));
const buds = { address: "A1", name: "TWS", battery: 0.8 }, mouse = { address: "B2", name: "MX", battery: -1 };
const net = (kind, name, on) => S.network({ kind, name }, on !== false);
const topics = l => l.map(x => S.words(x));

test("a device: its name, what it did, and its battery when it is known", () => {
    assert.strictEqual(S.words(S.device(buds, true)), "TWS connected 80%");
    assert.strictEqual(S.words(S.device(buds, false)), "TWS disconnected");
    assert.strictEqual(S.words(S.device(mouse, true)), "MX connected");
    assert.strictEqual(S.device(null, true), null);
});
test("the network in plain words", () => {
    assert.deepStrictEqual(["connected", "switched", "cable", "disconnected", "weak", "vpnOn", "vpnOff", "noInternet", "portal"].map(k => S.words(net(k, "Home"))),
        ["Joined Home", "Joined Home", "Cable connected", "Home disconnected", "Weak signal", "VPN on", "VPN off", "No internet", "Sign in to Home"]);
    assert.strictEqual(S.words(net("disconnected", "Home", false)), "Wi-Fi off");
    assert.strictEqual(S.words(net("connected", "")), "Joined Wi-Fi");
    for (const k of ["", "other"]) assert.strictEqual(net(k, "Home"), null, k);
});
test("the charger and a low battery", () => {
    assert.deepStrictEqual([S.charger("plugged", 64), S.charger("plugged", 100), S.charger("unplugged", 63.6), S.charger("full", 99)].map(S.words), ["Charging 64%", "Fully charged", "On battery 64%", "Fully charged"]);
    assert.strictEqual(S.low(5, 5), null); assert.strictEqual(S.words(S.empty(5)), "Plug in now 5%"); assert.strictEqual(S.words(S.low(10, 9)), "Battery low 9%"); assert.strictEqual(S.words(S.low(50, 50)), "Battery 50%"); assert.ok(!S.urgent(S.low(50, 50)) && S.urgent(S.low(20, 20)));
});
test("the billboard: two times, three for a low battery, once while others wait; long words take longer to go", () => {
    assert.deepStrictEqual([S.device(buds, true), S.low(20, 20), S.empty(5)].map(x => [S.times(x, false), S.times(x, true)]), [[2, 1], [3, 3], [3, 3]]);
    assert.ok(S.out(160) > S.out(60)); const all = 2 * (S.IN + S.REST + S.out(160)); assert.ok(all > 5000 && all < 8000, all);
});
test("one at a time: in the order they came, the newest of a topic only", () => {
    let l = S.add(S.add([], S.device(buds, true)), S.device(mouse, true)); assert.deepStrictEqual(topics(l), ["TWS connected 80%", "MX connected"]);
    // Wi-Fi that drops and comes back is one thing, and stays the one being said
    l = S.add(S.add([], net("disconnected", "Home")), S.charger("plugged", 64)); l = S.add(l, net("connected", "Home")); assert.deepStrictEqual(topics(l), ["Joined Home", "Charging 64%"]);
    // the same device again, waiting: it does not jump the queue
    l = S.add(S.add([], S.charger("plugged", 64)), S.device(buds, true)); l = S.add(l, S.device(buds, false)); assert.deepStrictEqual(topics(l), ["Charging 64%", "TWS disconnected"]);
});
test("a low battery goes before all the others, and nothing pushes it away", () => {
    let l = S.add(S.add([], S.device(buds, true)), S.low(10, 10)); assert.deepStrictEqual(topics(l), ["Battery low 10%", "TWS connected 80%"]);
    l = S.add(l, net("connected", "Home")); assert.strictEqual(S.words(l[0]), "Battery low 10%");
    l = S.add(l, S.charger("plugged", 10)); assert.ok(!topics(l).includes("Battery low 10%")); assert.ok(topics(l).includes("Charging 10%"));       // plugged in: no longer true
});
test("Bluetooth off: what was waiting about devices is old news; Wi-Fi off too", () => {
    let l = S.add(S.add(S.add([], S.device(buds, false)), S.device(mouse, false)), S.radio("bluetooth", false)); assert.deepStrictEqual(topics(l), ["Bluetooth off"]);
    l = S.add(S.add([], net("disconnected", "Home")), S.radio("wifi", false)); assert.deepStrictEqual(topics(l), ["Wi-Fi off"]);
});
test("many at once: a few are said, the first and the newest among them", () => {
    let l = []; for (let i = 0; i < 9; i++) l = S.add(l, S.device({ address: "X" + i, name: "D" + i, battery: -1 }, true));
    assert.strictEqual(l.length, S.MOST); assert.strictEqual(l[0].name, "D0"); assert.strictEqual(l[l.length - 1].name, "D8");
});
test("the island leaves it to the bar only where the bar can say it", () => {
    for (const k of ["bt", "net", "power"]) assert.deepStrictEqual([S.quiet(k, "mac", true), S.quiet(k, "island", true), S.quiet(k, "pill", true), S.quiet(k, "mac", false)], [true, false, false, false]);
    assert.strictEqual(S.quiet("low", "mac", true), false);       // a low battery: both say it
});
