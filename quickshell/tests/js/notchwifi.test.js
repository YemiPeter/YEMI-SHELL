// The island's Wi-Fi strip (qi/yemi/notchwifi/notchwifi.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchwifi/notchwifi.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.W={signalWord,moveKind,reachKind,weakNow,weakReset,title,status,warn,quiet,bytes,speed,detail,icon,arcs,holds,stripWidth,MIN_W,MAX_W};", C);
const W = C.W;
const J = v => JSON.parse(JSON.stringify(v));

test("which event a network change is", () => {
    assert.strictEqual(W.moveKind("Home", "", false), "connected");
    assert.strictEqual(W.moveKind("MTN 4G", "Home", false), "switched");
    assert.strictEqual(W.moveKind("", "Home", false), "disconnected");
    assert.strictEqual(W.moveKind("", "", true), "cable");
    assert.strictEqual(W.moveKind("", "", false), "");
    assert.strictEqual(W.reachKind("full"), "");
    assert.strictEqual(W.reachKind("limited"), "noInternet");
    assert.strictEqual(W.reachKind("none"), "noInternet");
    assert.strictEqual(W.reachKind("portal"), "portal");
    assert.strictEqual(W.reachKind("unknown"), "");
    assert.ok(W.holds("noInternet") && W.holds("portal") && !W.holds("weak"));
});

test("weak signal warns once until it comes back", () => {
    assert.strictEqual(W.weakNow(20, false), true);
    assert.strictEqual(W.weakNow(20, true), false);
    assert.strictEqual(W.weakNow(50, false), false);
    assert.strictEqual(W.weakNow(0, false), false);
    assert.strictEqual(W.weakReset(44), false);
    assert.strictEqual(W.weakReset(45), true);
});

test("the strip's words (W1, W3-W10)", () => {
    const c = { kind: "connected", name: "Linux For Me", signal: 85, band: "2.4 GHz" };
    assert.strictEqual(W.title(c), "Linux For Me");
    assert.strictEqual(W.status(c), "Connected");
    assert.strictEqual(W.detail(c, 0), "2.4 GHz");
    assert.strictEqual(W.status({ kind: "switched", from: "Linux For Me" }), "from Linux For Me");
    assert.strictEqual(W.detail({ kind: "switched", signal: 55 }, 0), "");
    assert.strictEqual(W.status({ kind: "disconnected" }), "Disconnected");
    assert.ok(W.quiet({ kind: "disconnected" }));
    assert.strictEqual(W.status({ kind: "noInternet" }), "No internet");
    assert.deepStrictEqual(J(W.detail({ kind: "noInternet" }, 0)), { button: "settings" });
    assert.deepStrictEqual(J(W.detail({ kind: "portal" }, 0)), { button: "open" });
    assert.ok(W.warn({ kind: "weak" }));
    assert.strictEqual(W.detail({ kind: "weak" }, 0), "");
    assert.strictEqual(W.detail({ kind: "connected", metered: true, signal: 60 }, 1.2 * 1073741824), "1.2 GB");
    assert.strictEqual(W.icon({ kind: "connected", metered: true }), "󰄜");
    assert.strictEqual(W.title({ kind: "cable", name: "" }), "Cable");
    assert.strictEqual(W.detail({ kind: "cable", speed: 1000 }, 0), "1 Gb/s");
    assert.strictEqual(W.detail({ kind: "cable", speed: 100 }, 0), "100 Mb/s");
    assert.strictEqual(W.title({ kind: "vpnOn", name: "wg0" }), "VPN on");
    assert.strictEqual(W.status({ kind: "vpnOn", name: "wg0" }), "wg0");
    assert.strictEqual(W.status({ kind: "vpnOff" }), "Tunnel down");
    assert.strictEqual(W.arcs({ kind: "disconnected", signal: 80 }), 0);
    assert.strictEqual(W.arcs({ kind: "weak", signal: 20 }), 20);
    for (const e of [c, { kind: "noInternet", name: "Linux For Me" }, { kind: "switched", name: "MTN 4G", from: "A very long network name indeed" },
                     { kind: "disconnected", name: "Home" }, { kind: "vpnOn", name: "wg0" }]) {
        const w = W.stripWidth(e, 0);
        assert.ok(w >= W.MIN_W && w <= W.MAX_W, e.kind + " width " + w);   // never long
    }
    assert.strictEqual(W.MAX_W, 250);
});
