// The Settings window's Dynamic Island page (qi/yemi/settingspages/islandsettings.js; owner, 2026-12-26): every
// switch writes a setting that exists, its first choice is that setting's default, and every choice is a value the
// island knows (docs/FLAGS.md lists them in backticks).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/settingspages/islandsettings.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.S={MATERIALS,LOOKS,NOTIF_POP,CARDS,current};", C);
const S = C.S;
const flagsQml = fs.readFileSync(path.join(__dirname, "../../singletons/Flags.qml"), "utf8");
const flagsMd = fs.readFileSync(path.join(__dirname, "../../../docs/FLAGS.md"), "utf8");

function defaultOf(name) {
    const m = new RegExp("property (?:string|bool) " + name + ": (\"[^\"]*\"|true|false)").exec(flagsQml);
    assert.ok(m, name + " is not in Flags.qml");
    return m[1] === "true" ? true : m[1] === "false" ? false : m[1].slice(1, -1);
}
function docRow(name) {
    const row = flagsMd.split("\n").find(l => l.startsWith("| `" + name + "`"));
    assert.ok(row, name + " is not in docs/FLAGS.md");
    return row;
}

test("every look writes a real setting; the first choice is its default; each choice is in the docs", () => {
    const all = S.LOOKS.concat([{ flag: "islandMaterial", options: S.MATERIALS }, { flag: "islandNotifPop", options: S.NOTIF_POP }]);
    for (const l of all) {
        assert.strictEqual(defaultOf(l.flag), l.options[0].key, l.flag + " default");
        const row = docRow(l.flag);
        for (const o of l.options) assert.ok(row.includes("`" + o.key + "`"), l.flag + " choice " + o.key);
        assert.strictEqual(new Set(l.options.map(o => o.key)).size, l.options.length, l.flag + " twice");
    }
});

test("every card switch is a real setting, on by default", () => {
    for (const c of S.CARDS) assert.strictEqual(defaultOf(c.flag), true, c.flag);
});

test("an unknown value shows the default", () => {
    assert.strictEqual(S.current("stacks", S.LOOKS[0].options), "stacks");
    assert.strictEqual(S.current("nonsense", S.LOOKS[0].options), "apps");
    assert.strictEqual(S.current(undefined, S.MATERIALS), "dynamic");
});
