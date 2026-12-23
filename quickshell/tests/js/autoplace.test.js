// Weather place from the internet connection (owner, 2026-12-23): qi/yemi/weather/autoplace.js
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");
const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/weather/autoplace.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.A={fromIpInfo,needsLocate,MAX_AGE_MS,URL};", C);
const A = C.A;

test("fromIpInfo reads the coordinates and the city", () => {
    const p = A.fromIpInfo(JSON.stringify({ city: "Ikeja", region: "Lagos", country: "NG", loc: "6.6018,3.3515" }));
    assert.strictEqual(p.loc, "6.6018,3.3515");
    assert.strictEqual(p.city, "Ikeja");
});

test("fromIpInfo falls back to the region when there is no city", () => {
    assert.strictEqual(A.fromIpInfo(JSON.stringify({ region: "Lagos", loc: "6.5,3.3" })).city, "Lagos");
    assert.strictEqual(A.fromIpInfo(JSON.stringify({ loc: "6.5,3.3" })).city, "");
});

test("fromIpInfo refuses anything that is not a real place", () => {
    for (const bad of ["", "not json", "{}", JSON.stringify({ loc: "" }), JSON.stringify({ loc: "abc,def" }),
                       JSON.stringify({ loc: "95,10" }), JSON.stringify({ loc: "10,190" }), JSON.stringify({ loc: "1,2,3" }),
                       JSON.stringify({ bogon: true }), "null", "[]"])
        assert.strictEqual(A.fromIpInfo(bad), null, bad);
});

test("needsLocate: no place yet, or the last look is older than the limit", () => {
    const now = 10 * A.MAX_AGE_MS;
    assert.strictEqual(A.needsLocate("", 0, now), true);
    assert.strictEqual(A.needsLocate("6.5,3.3", now - 1000, now), false);
    assert.strictEqual(A.needsLocate("6.5,3.3", now - A.MAX_AGE_MS - 1, now), true);
    assert.ok(A.MAX_AGE_MS >= 3600000 && A.MAX_AGE_MS <= 6 * 3600000);
});

test("the lookup is https", () => {
    assert.ok(/^https:\/\//.test(A.URL));
});
