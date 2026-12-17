// Tests for modules/island/lib/notify.js (which notifications the island banners, and for how long).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const N = load("notify.js", ISLAND);
const plain = x => JSON.parse(JSON.stringify(x));
const n = (id, o) => Object.assign({ id, urgency: 1, expireTimeout: -1 }, o || {});

test("newPopups: only popups not bannered yet, oldest first", () => {
    const a = n(1), b = n(2), c = n(3);
    assert.deepEqual(plain(N.newPopups([a, b, c], { 1: true }).map(x => x.id)), [2, 3]);
    assert.deepEqual(plain(N.newPopups([a], { 1: true })), []);
    assert.deepEqual(plain(N.newPopups([], {})), []);
    assert.deepEqual(plain(N.newPopups(null, null)), []);
    assert.deepEqual(plain(N.newPopups([null, a], {}).map(x => x.id)), [1]);
});

test("bannerDuration: critical stays, app timeout clamped to 2-15 s, else the default", () => {
    assert.equal(N.bannerDuration(n(1, { urgency: 2 }), 5000, 2), 0);
    assert.equal(N.bannerDuration(n(1, { expireTimeout: 1 }), 5000, 2), 2000);
    assert.equal(N.bannerDuration(n(1, { expireTimeout: 8 }), 5000, 2), 8000);
    assert.equal(N.bannerDuration(n(1, { expireTimeout: 60 }), 5000, 2), 15000);
    assert.equal(N.bannerDuration(n(1), 5000, 2), 5000);
    assert.equal(N.bannerDuration(n(1, { expireTimeout: 0 }), 5000, 2), 5000);
});

test("bannerPriority: critical above everything latto shows, others below alerts", () => {
    assert.equal(N.bannerPriority(n(1, { urgency: 2 }), 2), 95);
    assert.equal(N.bannerPriority(n(1), 2), 65);
});
