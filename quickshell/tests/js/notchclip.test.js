// The island's Clipboard page (qi/yemi/notchclip/notchclip.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchclip/notchclip.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.X={LOOKS,look,WIDTH,HEIGHT,MARGIN,GAP,HEAD_H,PIN_H,COLS,TILE_H,TILE_W,INNER_W,size,FILTERS,kind,filter,pinned,unpinned,host,linkPath,ink,highlight,age,line,from,allPaths,CLEAR_ARM_MS};", C);
const X = C.X;
const J = v => JSON.parse(JSON.stringify(v));

test("looks: the board (C) by default, the row (A) to choose", () => {
    assert.strictEqual(X.look(undefined), "board");
    assert.strictEqual(X.look("row"), "row");
    assert.strictEqual(X.look("x"), "board");
});

test("the board fits the island: header, pinned card, two rows of tiles", () => {
    assert.strictEqual(X.COLS * X.TILE_W + (X.COLS - 1) * X.GAP, X.INNER_W);
    assert.ok(X.HEAD_H + X.GAP + X.PIN_H + X.GAP + 2 * X.TILE_H + X.GAP <= X.HEIGHT - X.MARGIN);
    assert.deepStrictEqual(J(X.size(1)), { width: 800, height: 300 });
});

test("kinds: the backend's, code told from text, short colours", () => {
    assert.strictEqual(X.kind({ kind: "image" }), "image");
    assert.strictEqual(X.kind({ kind: "link", text: "https://x.org" }), "link");
    assert.strictEqual(X.kind({ kind: "text", text: "function clock(ms) {\n}" }), "code");
    assert.strictEqual(X.kind({ kind: "text", text: "const a = 1" }), "code");
    assert.strictEqual(X.kind({ kind: "text", text: "#abc" }), "color");
    assert.strictEqual(X.kind({ kind: "text", text: "Meet at 7" }), "text");
    assert.strictEqual(X.kind(null), "text");
});

test("filters and search", () => {
    const items = [
        { text: "Meet at 7", kind: "text", sourceApp: "Discord", tags: ["plans"] },
        { text: "#7c5cff", kind: "color", favorite: true },
        { text: "https://github.com/a", kind: "link", pinned: true },
        { text: "", kind: "image", sourceApp: "Screenshot" }];
    assert.strictEqual(X.filter(items, "all", "").length, 4);
    assert.deepStrictEqual(J(X.filter(items, "favorite", "").map(x => x.text)), ["#7c5cff"]);
    assert.strictEqual(X.filter(items, "link", "").length, 1);
    assert.strictEqual(X.filter(items, "all", "discord").length, 1);
    assert.strictEqual(X.filter(items, "all", "PLANS").length, 1);       // tags, any case
    assert.strictEqual(X.filter(items, "image", "screen").length, 1);
    assert.strictEqual(X.filter(items, "text", "github").length, 0);
    assert.strictEqual(X.pinned(items).length, 1);
    assert.strictEqual(X.unpinned(items).length, 3);
});

test("links, colours and code", () => {
    assert.strictEqual(X.host("https://me@github.com/YemiPeter/YEMI-SHELL?x=1"), "github.com");
    assert.strictEqual(X.linkPath("https://github.com/YemiPeter/YEMI-SHELL"), "/YemiPeter/YEMI-SHELL");
    assert.strictEqual(X.linkPath("https://github.com"), "");
    assert.strictEqual(X.ink("#ffffff"), "#111114");
    assert.strictEqual(X.ink("#7c5cff"), "#ffffff");
    assert.strictEqual(X.ink("#ff0"), "#111114");
    assert.strictEqual(X.ink("#a0a0a0"), "#111114");   // light grey takes dark text
    assert.strictEqual(X.ink("#808080"), "#ffffff");
    assert.strictEqual(X.ink("nope"), "#ffffff");
    const h = X.highlight('if (a < 2) { return "x" }');
    assert.ok(h.includes("&lt;") && !h.includes("<2"));                   // escaped before the colours
    assert.ok(h.includes('<font color="#d79bff">return</font>'));
    assert.ok(h.includes('<font color="#94d6fc">2</font>'));
    assert.ok(X.highlight("a\nb").includes("<br>"));
});

test("age, the one line and where it came from", () => {
    const now = 1_800_000_000_000;
    assert.strictEqual(X.age(now / 1000 - 20, now), "now");
    assert.strictEqual(X.age(now / 1000 - 240, now), "4m");
    assert.strictEqual(X.age(now / 1000 - 7200, now), "2h");
    assert.strictEqual(X.age(now / 1000 - 75 * 60, now), "1h");
    assert.strictEqual(X.age(now / 1000 - 3 * 86400, now), "3d");
    assert.strictEqual(X.line({ kind: "image" }), "Picture");
    assert.strictEqual(X.line({ kind: "link", text: "https://github.com/a" }), "github.com");
    assert.strictEqual(X.line({ kind: "text", text: "  first\nsecond" }), "first");
    assert.strictEqual(X.from({ kind: "text", text: "hi", sourceApp: "Discord", added: now / 1000 - 60 }, now), "Discord · 1m");
    assert.strictEqual(X.from({ kind: "color", text: "#fff", added: now / 1000 }, now), "Colour · now");
});

test("clear all: every clip once, pinned and favourites too", () => {
    const items = [{ path: "/a", pinned: true }, { path: "/b", favorite: true }, { path: "/c" }, { path: "/a" }, { path: "" }, null];
    assert.deepStrictEqual(J(X.allPaths(items)), ["/a", "/b", "/c"]);
    assert.deepStrictEqual(J(X.allPaths(null)), []);
    assert.ok(X.CLEAR_ARM_MS >= 2000 && X.CLEAR_ARM_MS <= 5000);
});
