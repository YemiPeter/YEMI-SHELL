// Settings → Menu Bar (qi/yemi/settingspages/barpage.js) and its place in the list of pages.
const { test } = require("node:test");
const assert = require("node:assert");
const fs = require("node:fs");
const path = require("node:path");
const { load } = require("./load.js");
const DIR = path.resolve(__dirname, "../../qi/yemi/settingspages");
const QI = path.resolve(DIR, "../..");
const B = load("barpage.js", DIR);
const plain = x => JSON.parse(JSON.stringify(x));
const catalog = JSON.parse(fs.readFileSync(path.join(QI, "settingsapp/catalog.json"), "utf8"));
const page = id => catalog.find(p => p.id === id);
const file = name => fs.readFileSync(path.join(DIR, name + ".qml"), "utf8");

test("hiding the bar: on and off, and the old page's two finer choices are read", () => {
    assert.deepStrictEqual(["always", "desktop", "fullscreen", "never"].map(m => B.hides({ hideMode: m })), [true, true, false, false]);
    assert.deepStrictEqual([true, false].map(a => B.hides({ hideMode: "", autoHide: a })), [true, false]);
    assert.deepStrictEqual(plain([B.hideWrites(true), B.hideWrites(false)]), [{ hideMode: "always", autoHide: true }, { hideMode: "never", autoHide: false }]);
    for (const on of [true, false]) assert.strictEqual(B.hides(B.hideWrites(on)), on);
});

test("colours: the four the bar knows, and an unknown one follows the wallpaper", () => {
    assert.deepStrictEqual(plain(B.COLOURS).map(c => c.key), ["auto", "light", "dark", "custom"]);
    assert.strictEqual(B.colour("dark").short, "Dark");
    assert.strictEqual(B.colour("sepia").key, "auto");
});

test("how many buttons show", () => {
    assert.deepStrictEqual([B.count(7, 7), B.count(5, 7), B.count(0, 7)], ["All", "5 of 7", "0 of 7"]);
});

test("the bar and the island are two pages, each with its own pages behind its rows", () => {
    assert.strictEqual(new Set(catalog.map(p => p.id)).size, catalog.length);
    assert.ok(!page("bar-island"), "the page that held both is back");
    assert.deepStrictEqual([page("island").title, page("menubar").title], ["Dynamic Island", "Menu Bar"]);
    assert.strictEqual(page("island").legacy, "RosaPage");
    const under = id => catalog.filter(p => p.parent === id).map(p => p.id).sort();
    assert.deepStrictEqual(under("menubar"), ["bar-colours", "bar-controls", "bar-datetime"]);
    assert.ok(under("island").includes("island-battery") && !page("island-face"));
    for (const id of ["menubar", ...under("menubar"), "island-battery", "bot"]) {
        const p = page(id);
        assert.ok(fs.existsSync(path.join(QI, "ui/settings/pages", p.legacy + ".qml")), id + " has no file");
        assert.ok(fs.existsSync(path.join(QI, "assets/icons/settings-png", p.icon)), id + " has no icon");
    }
    const bar = file("BarPage");
    for (const id of under("menubar")) assert.ok(bar.includes('root.navigate("' + id + '")'), id + " has no row");
    assert.ok(file("BatteryTimerCard").includes('openPage("island-battery")'));
    assert.ok(!page("bot").parent, "the bot has a page of its own");
});

test("the search finds every row of the bar's page by its name", () => {
    const labels = [...file("BarPage").matchAll(/label: "([^"]+)"/g)].map(m => m[1]).sort();
    assert.strictEqual(labels.length, 10);
    assert.deepStrictEqual([...page("menubar").terms].sort(), labels);
    assert.deepStrictEqual(page("bar-colours").terms, plain(B.COLOURS).map(c => c.label));
    const Panel = load("barpanel.js", path.join(QI, "yemi/barpanel"));
    assert.deepStrictEqual(page("bar-controls").terms, plain(Panel.BUTTONS).map(b => b.name));
    assert.ok(page("island").terms.includes("Battery messages"));
});

test("the sidebar: one section with the island and the bar, first, and no page twice", () => {
    const src = fs.readFileSync(path.join(QI, "services/SettingsCatalog.qml"), "utf8");
    const at = src.indexOf("readonly property var groups:[");
    const groups = src.slice(at, src.indexOf("\n ]", at)).match(/\[[^\[\]]*\]/g).map(g => g.match(/'[^']+'/g).map(w => w.slice(1, -1)));
    assert.deepStrictEqual(groups[0], ["island", "bot", "menubar"]);
    const all = groups.flat();
    assert.strictEqual(new Set(all).size, all.length);
});
