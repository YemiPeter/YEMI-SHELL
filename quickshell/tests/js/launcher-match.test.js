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

test("launchpadPose: open = normal size, fully shown; closed = 6% bigger, invisible (macOS Launchpad)", () => {
    assert.deepEqual(plain(M.launchpadPose(1)), { scale: 1, opacity: 1 });
    assert.deepEqual(plain(M.launchpadPose(0)), { scale: 1.06, opacity: 0 });
    assert.deepEqual(plain(M.launchpadPose(0.5)), { scale: 1.03, opacity: 0.5 });
});

test("launchGrid: eight by five fits every screen, in the middle, above the dots", () => {
    for (const [w, h] of [[1920, 1080], [1366, 768], [2560, 1440], [3840, 2160], [1280, 800], [1080, 1920], [3440, 1440]]) {
        const g = M.launchGrid(w, h), at = w + "x" + h;
        assert.ok(Math.abs(g.left * 2 + 8 * g.cellW - w) < 0.01, at + ": in the middle");
        assert.ok(g.top > g.search + 17, at + ": under the search field");
        assert.ok(g.top + 4 * g.cellH + 12 + g.tile + 30 < g.dots - 12, at + ": the last name is above the dots");
        assert.ok(g.tile <= g.cellW * 0.6 && 12 + g.tile + 30 <= g.cellH, at + ": an icon stays in its place");
        assert.ok(g.tile >= 24, at);
    }
    assert.equal(M.launchGrid(1920, 1080).tile, 80);
});

test("iconShape: which icons bring their own square", () => {
    const n = 56, draw = f => Array.from({ length: n * n }, (_, i) => f(i % n + 0.5, Math.floor(i / n) + 0.5) ? 255 : 0);
    // a rounded square from a to b
    const round = (a, b, c) => (x, y) => { const m = v => Math.max(a + c - v, 0, v - (b - c)); return x > a && x < b && y > a && y < b && Math.hypot(m(x), m(y)) <= c; };
    const squircle = M.iconShape(draw(round(4, 52, 11)), n);
    assert.deepEqual(plain(squircle), { own: true, sharp: false, size: 48 / 56, x: 0, y: 0 });
    assert.equal(M.iconShape(draw(round(4, 53, 11)), n).x, 0);                        // half a dot is rounding
    assert.equal(M.iconShape(draw(round(4, 48, 11)), n).x, -2 / 56);                  // really off the middle
    assert.deepEqual(plain(M.iconShape(draw(() => true), n)), { own: true, sharp: true, size: 1, x: 0, y: 0 });
    const own = f => M.iconShape(draw(f), n).own;
    assert.equal(own((x, y) => Math.hypot(x - 28, y - 28) < 28), false, "a circle");
    assert.equal(own((x, y) => x > 18 && x < 38), false, "a narrow one");
    assert.equal(own((x, y) => Math.abs(x - 28) + Math.abs(y - 28) < 28), false, "a loose drawing");
    assert.equal(own(round(20, 36, 4)), false, "a small square in the middle");
    assert.equal(own((x, y) => round(4, 50, 10)(x, y) || Math.hypot(x - 44, y - 44) < 9), true, "a square with a badge");
    assert.deepEqual(plain(M.iconShape(draw(() => false), n)), { own: false, sharp: false, size: 1, x: 0, y: 0 }, "nothing drawn");
});

test("turn: pages stop at both ends", () => {
    assert.equal(M.turn(0, 3, 1), 1);
    assert.equal(M.turn(2, 3, 1), 2);
    assert.equal(M.turn(0, 3, -1), 0);
    assert.equal(M.turn(0, 1, 1), 0);
});

test("rowMove: up and down stay on the page; a shorter last row takes its last app", () => {
    // 8 x 5 = 40 on a page, 45 apps
    assert.equal(M.rowMove(0, 45, 8, 5, 1), 8);
    assert.equal(M.rowMove(8, 45, 8, 5, -1), 0);
    assert.equal(M.rowMove(3, 45, 8, 5, -1), 3);
    assert.equal(M.rowMove(35, 45, 8, 5, 1), 35);      // not on to the next page
    assert.equal(M.rowMove(41, 45, 8, 5, -1), 41);     // nor back to the one before
    assert.equal(M.rowMove(41, 45, 8, 5, 1), 41);      // the only row there
    assert.equal(M.rowMove(6, 12, 8, 5, 1), 11);
    assert.equal(M.rowMove(0, 0, 8, 5, 1), 0);
});
