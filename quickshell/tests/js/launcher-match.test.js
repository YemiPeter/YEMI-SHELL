// Tests for modules/island/launcher/lib/match.js (search, sort and moves for the island launcher,
// logic taken from pibble's services/Apps.qml and launcher/LauncherState.qml).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, LAUNCHER } = require("./load");
const M = load("match.js", LAUNCHER);
const plain = x => JSON.parse(JSON.stringify(x));
const app = (id, name) => ({ id, name });

test("fuzzyScore: subsequence match, null when a letter is missing, start-of-word beats middle", () => {
    assert.equal(M.fuzzyScore("firefox", "fx") !== null, true);
    assert.equal(M.fuzzyScore("firefox", "fz"), null);
    assert.ok(M.fuzzyScore("firefox", "fire") > M.fuzzyScore("bonfire", "fire"));
    assert.equal(M.fuzzyScore("visual studio code", "vis code") !== null, true);
    assert.equal(M.fuzzyScore("visual studio code", "vis zzz"), null);
    // exact score pins every bonus: start 8, two consecutive 5+6, prefix 10, length -0.3
    assert.ok(Math.abs(M.fuzzyScore("abc", "abc") - 28.7) < 1e-9);
    // after a separator 6, gap penalty -2, contains 6, length -0.3
    assert.ok(Math.abs(M.fuzzyScore("x-b", "b") - 9.7) < 1e-9);
});

test("sortApps: no query sorts by launch count, then name", () => {
    const apps = [app("b", "Brave"), app("a", "Alacritty"), app("k", "Kitty")];
    assert.deepEqual(plain(M.sortApps(apps, { k: 5 }, "").map(a => a.id)), ["k", "a", "b"]);
    assert.deepEqual(plain(M.sortApps(apps, {}, "  ").map(a => a.id)), ["a", "b", "k"]);
});

test("sortApps: a query keeps only matches; launch count first, then score", () => {
    const apps = [app("f", "Firefox"), app("b", "Bonfire"), app("k", "Kitty")];
    assert.deepEqual(plain(M.sortApps(apps, {}, "fire").map(a => a.id)), ["f", "b"]);
    assert.deepEqual(plain(M.sortApps(apps, { b: 3 }, "fire").map(a => a.id)), ["b", "f"]);
    assert.deepEqual(plain(M.sortApps(apps, {}, "zzz")), []);
    assert.deepEqual(plain(M.sortApps(null, null, "")), []);
});

test("filterWalls: carousel keeps every wallpaper in order; grid filters by name", () => {
    const walls = [{ path: "/w/forest.png" }, { path: "/w/sea.jpg" }, { path: "/w/forest-night.png" }];
    assert.deepEqual(plain(M.filterWalls(walls, "forest", "carousel").map(w => w.path)), walls.map(w => w.path));
    assert.deepEqual(plain(M.filterWalls(walls, "forest", "grid").map(w => w.path)), ["/w/forest.png", "/w/forest-night.png"]);
    assert.deepEqual(plain(M.filterWalls(walls, "", "grid").map(w => w.path)), walls.map(w => w.path));
    assert.equal(M.wallName({ path: "/w/forest-night.png" }), "forest-night");
});

test("hMove wraps around the list; empty list stays at 0", () => {
    assert.equal(M.hMove(0, 5, -1), 4);
    assert.equal(M.hMove(4, 5, 1), 0);
    assert.equal(M.hMove(2, 0, 1), 0);
});

test("vMove walks a column through every page, then to the next column", () => {
    // 4 columns x 3 rows = 12 per page, 20 items
    assert.equal(M.vMove(0, 20, 4, 3, 1), 4);
    assert.equal(M.vMove(8, 20, 4, 3, 1), 12);       // last row of page 0 -> first row of page 1, same column
    assert.equal(M.vMove(16, 20, 4, 3, 1), 1);       // column 0 exhausted -> top of column 1
    assert.equal(M.vMove(4, 20, 4, 3, -1), 0);
    assert.equal(M.vMove(12, 20, 4, 3, -1), 8);      // first row of page 1 -> last row of page 0
    assert.equal(M.vMove(1, 20, 4, 3, -1), 16);      // top of column 1 -> bottom-most of column 0
    assert.equal(M.vMove(3, 0, 4, 3, 1), 0);
});

test("wrapStep wraps the carousel both ways", () => {
    assert.equal(M.wrapStep(0, 3, -1), 2);
    assert.equal(M.wrapStep(2, 3, 1), 0);
    assert.equal(M.wrapStep(1, 3, 4), 2);
    assert.equal(M.wrapStep(0, 0, 1), 0);
});

test("indexOfPath: where the wallpaper in use sits in the list, 0 when it is not there", () => {
    const walls = [{ path: "/w/a.png" }, { path: "/w/b.png" }];
    assert.equal(M.indexOfPath(walls, "/w/b.png"), 1);
    assert.equal(M.indexOfPath(walls, "/w/zzz.png"), 0);
    assert.equal(M.indexOfPath(walls, ""), 0);
    assert.equal(M.indexOfPath(null, "/w/a.png"), 0);
});

test("wheelSteps: one move per 120 of wheel, the rest carried over; wheel up moves back", () => {
    assert.deepEqual(plain(M.wheelSteps(0, -120)), { steps: 1, acc: 0 });
    assert.deepEqual(plain(M.wheelSteps(0, 120)), { steps: -1, acc: 0 });
    assert.deepEqual(plain(M.wheelSteps(0, -60)), { steps: 0, acc: -60 });
    assert.deepEqual(plain(M.wheelSteps(-60, -60)), { steps: 1, acc: 0 });
    assert.deepEqual(plain(M.wheelSteps(0, -360)), { steps: 3, acc: 0 });
});

test("morphRect: the island's rounded box at 0, the full screen at 1, halfway in between", () => {
    const island = { x: 855, y: 8, w: 210, h: 36, r: 18 };
    assert.deepEqual(plain(M.morphRect(0, 1920, 1080, island)), { x: 855, y: 8, w: 210, h: 36, r: 18 });
    assert.deepEqual(plain(M.morphRect(1, 1920, 1080, island)), { x: 0, y: 0, w: 1920, h: 1080, r: 0 });
    assert.deepEqual(plain(M.morphRect(0.5, 1920, 1080, island)), { x: 427.5, y: 4, w: 1065, h: 558, r: 9 });
});
