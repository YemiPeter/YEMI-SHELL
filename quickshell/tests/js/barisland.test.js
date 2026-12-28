// Settings → Bar & Island (qi/yemi/settingspages/barisland.js): its tabs, rows and pages in every desktop style.
const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { load } = require("./load.js");
const DIR = path.resolve(__dirname, "../../qi/yemi/settingspages");
const B = load("barisland.js", DIR);
const plain = x => JSON.parse(JSON.stringify(x));
const EVERYTHING = ["barTime", "fonts", "screens"];
const rows = (style, have) => plain(B.tabs(style, have)).flatMap(t => t.sections.flatMap(s => s.rows));
const names = (style, have) => plain(B.tabs(style, have)).map(t => t.name).join(", ");
const catalog = JSON.parse(fs.readFileSync(path.resolve(DIR, "../../settingsapp/catalog.json"), "utf8"));

test("five tabs in the Mac style, three with the island alone, only the desktop style with the Pill", () => {
    assert.strictEqual(names("quickintosh", ["barTime"]), "Bar, Date and time, Island, Pop-ups and calls, Advanced");
    assert.strictEqual(names("island", []), "Island, Pop-ups and calls, Advanced");
    assert.deepStrictEqual(rows("pill", EVERYTHING).map(r => r.id), ["styleOfPill"]);
    assert.ok(!rows("island", EVERYTHING).some(r => r.id === "face" || r.id === "controls"));
});

test("every row has its own id, and every link leads to a page that shows in the same style", () => {
    const all = plain(B.catalog(catalog));
    assert.strictEqual(new Set(all.map(p => p.id)).size, all.length);
    for (const style of ["quickintosh", "island", "pill"]) for (const have of [EVERYTHING, ["islandTime"]]) {
        const list = rows(style, have);
        assert.strictEqual(new Set(list.map(r => r.id)).size, list.length);
        assert.strictEqual(new Set(list.map(r => r.name)).size, list.length, "two rows with one name");
        for (const r of list.filter(x => x.kind === "link")) {
            const p = all.find(x => x.id === r.page);
            assert.ok(p, r.id + " leads nowhere");
            assert.ok(B.shows(p, style), r.id + " leads to a page that does not show in " + style);
        }
    }
});

test("every page can be reached from a row, has a file and is drawn by BarIslandSub", () => {
    const linked = new Set(plain(B.TABS).flatMap(t => t.sections.flatMap(s => s.rows.map(r => r.page))));
    const sub = fs.readFileSync(path.join(DIR, "BarIslandSub.qml"), "utf8");
    for (const p of plain(B.PAGES)) {
        assert.ok(fs.existsSync(path.resolve(DIR, path.basename(p.legacy) + ".qml")), p.id);
        assert.ok(fs.existsSync(path.resolve(DIR, "../../assets/icons/settings-png", p.icon)), p.id + " has no icon");
        if (p.id === B.PAGE) continue;
        assert.ok(linked.has(p.id), p.id + " has no row");
        assert.strictEqual(p.parent, B.PAGE);
        assert.ok(sub.includes('"' + p.id + '":'), p.id + " is not drawn");
    }
});

test("the two pages it replaces are gone from the list, and their names open the right tab", () => {
    const ids = plain(B.catalog(catalog)).map(p => p.id);
    assert.ok(!ids.includes("menubar") && !ids.includes("island") && ids.includes("bar-island") && ids.includes("weather"));
    const at = (what, style) => B.tabOf(what, style || "quickintosh", ["barTime"]);
    assert.deepStrictEqual(["menubar", "TopBarPage", "island", "RosaPage"].map(w => at(w)), ["bar", "bar", "island", "island"]);
    for (const w of Object.keys(plain(B.ALIASES))) assert.ok(plain(B.OLD)[w], w);
    assert.strictEqual(at("Workspace pop-up"), "popups");
    assert.strictEqual(at("reset"), "advanced");
    assert.strictEqual(at("Calls, battery and timer"), "popups");
    assert.strictEqual(at("bar-island"), "");
    assert.strictEqual(at("menubar", "island"), "");                  // no bar there
});

test("rows that need something show only with it", () => {
    const ids = have => rows("quickintosh", have).map(r => r.id);
    assert.ok(ids(["barTime"]).includes("design") && ids(["barTime"]).includes("clock") && !ids(["barTime"]).includes("font") && !ids(["barTime"]).includes("clockDesign"));
    assert.ok(ids(["barTime", "fonts"]).includes("font"));
    assert.ok(ids(["islandTime"]).includes("clockDesign") && !ids(["islandTime"]).includes("design") && !ids(["islandTime"]).includes("date"));
    assert.ok(!ids([]).includes("screens") && ids(["screens"]).includes("screens"));
});

test("the search finds every row there is in the style", () => {
    const p = plain(B.PAGES)[0];
    assert.deepStrictEqual(plain(B.terms(p, "pill")), ["Desktop style"]);
    const mac = plain(B.terms(p, "quickintosh"));
    for (const n of ["Hide when not in use", "Font", "Face", "Privacy dot"]) assert.strictEqual(mac.includes(n), n !== "Privacy dot", n);
    assert.strictEqual(new Set(mac).size, mac.length);
    for (const n of mac) assert.ok(B.tabOf(n, "quickintosh", EVERYTHING), n);
    assert.deepStrictEqual(plain(B.terms({ id: "x", terms: ["a"] }, "pill")), ["a"]);
});

test("the tab that was open comes back, unless the style has no such tab", () => {
    const all = B.tabs("quickintosh", []);
    assert.strictEqual(B.start(all), "bar");
    B.remember("popups");
    assert.strictEqual(B.start(all), "popups");
    assert.strictEqual(B.start(B.tabs("pill", [])), "advanced");
});

test("hiding the bar: on and off, and the old page's two finer choices are read", () => {
    assert.deepStrictEqual(["always", "desktop", "fullscreen", "never"].map(m => B.hides({ hideMode: m })), [true, true, false, false]);
    assert.strictEqual(B.hides({ hideMode: "", autoHide: true }), true);
    for (const on of [true, false]) assert.strictEqual(B.hides(B.hideWrites(on)), on);
    assert.deepStrictEqual(JSON.parse(JSON.stringify([B.hideWrites(true), B.hideWrites(false)])),
        [{ hideMode: "always", autoHide: true }, { hideMode: "never", autoHide: false }]);
});

test("cards keep their place while they are switched, and move past the next one that shows", () => {
    const all = ["a", "b", "c", "d"];
    assert.deepStrictEqual(plain(B.order(["c", "a"], all)), ["c", "a", "b", "d"]);
    const list = ["c", "a", "b", "d"];
    assert.deepStrictEqual(plain(B.flip(list, ["c", "b"], "a")), ["c", "a", "b"]);
    assert.deepStrictEqual(plain(B.flip(list, ["c", "a", "b"], "a")), ["c", "b"]);
    assert.deepStrictEqual(plain(B.shift(list, ["c", "b"], "c", 1)), ["a", "b", "c", "d"]);      // past b: a is off
    assert.deepStrictEqual(plain(B.shift(list, ["c", "b"], "b", -1)), ["b", "c", "a", "d"]);
    assert.deepStrictEqual(plain(B.shift(list, ["c", "b"], "b", 1)), list);
    assert.deepStrictEqual(plain(B.shift(list, ["c", "b"], "c", -1)), list);
});

test("an unknown pick shows the first choice", () => {
    assert.strictEqual(B.pick(B.MATERIALS, "glass").key, "dynamic");
    assert.strictEqual(B.pick(B.STYLES, "island").label, "Dynamic Island");
});
