// Tests for modules/pill/lib/binds.js (the Hyprland Lua keybind parser/editor).
// Run: node --test quickshell/tests/js/
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, repoFile } = require("./load");
const B = load("binds.js");
// Values built inside the VM have a different Array/Object prototype; compare as plain data.
const plain = x => JSON.parse(JSON.stringify(x));

const SAMPLE = [
    'local mod = "SUPER"',
    'local modS = "SUPER + SHIFT"',
    'local alt = "ALT"',
    '',
    'hl.bind(mod .. " + Q", hl.dsp.window.close())',
    'hl.bind(modS .. " + Return", hl.dsp.exec_cmd("kitty"))  -- Terminal',
    'hl.bind(mod .. " + 1", hl.dsp.focus({ workspace = 1 }))',
    'hl.bind(mod .. " + " .. i, hl.dsp.focus({ workspace = i }))',
    'hl.bind("Menu", hl.dsp.exec_cmd("fuzzel"))',
    'hl.bind(mod .. " + left", hl.dsp.window.resize({ x = -20, y = 0 }), { repeating = true })',
    'hl.bind(mod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })',
    'hl.bind(mod .. " + S", hl.dsp.exec_cmd("sh -c \\"echo hi, there\\""))',
    '-- hl.bind(mod .. " + Z", hl.dsp.window.close())',
    ''
].join("\n");

test("readMod / readLocals", () => {
    assert.equal(B.readMod(SAMPLE), "SUPER");
    assert.equal(B.readMod("-- nothing"), "SUPER");
    assert.deepEqual(Object.assign({}, B.readLocals(SAMPLE)), { mod: "SUPER", modS: "SUPER + SHIFT", alt: "ALT" });
});

test("splitArgs respects nesting, quotes and escaped quotes", () => {
    assert.deepEqual(plain(B.splitArgs('"a", b')), ['"a"', "b"]);
    assert.deepEqual(plain(B.splitArgs('f(1, 2), { x = 1, y = 2 }, [3, 4]')), ["f(1, 2)", "{ x = 1, y = 2 }", "[3, 4]"]);
    assert.deepEqual(plain(B.splitArgs('"a, b", c')), ['"a, b"', "c"]);
    assert.deepEqual(plain(B.splitArgs('"say \\"hi, you\\"", c')), ['"say \\"hi, you\\""', "c"]);
    assert.deepEqual(plain(B.splitArgs('"a\\\\", b')), ['"a\\\\"', "b"]);   // ends in an escaped backslash
});

test("resolveCombo: literal, alias, dynamic and unknown forms", () => {
    const L = { mod: "SUPER", modS: "SUPER + SHIFT" };
    assert.deepEqual(Object.assign({}, B.resolveCombo('"SUPER + F12"', "SUPER", L)), { combo: "SUPER + F12", dynamic: false });
    assert.deepEqual(Object.assign({}, B.resolveCombo('modS .. " + W"', "SUPER", L)), { combo: "SUPER + SHIFT + W", dynamic: false });
    assert.deepEqual(Object.assign({}, B.resolveCombo('mod .. " + " .. i', "SUPER", L)), { combo: "SUPER + ", dynamic: true });
    assert.equal(B.resolveCombo('mod .. " + A"', "SUPER", {}).combo, "SUPER + A");       // falls back to modValue
    assert.equal(B.resolveCombo('weird .. " + A"', "SUPER", {}).combo, "weird + A");     // unknown alias kept
    assert.equal(B.resolveCombo("someFunc()", "SUPER", {}).dynamic, true);
});

test("parse finds real binds and skips comments, blanks and locals", () => {
    const e = B.parse(SAMPLE);
    assert.equal(e.length, 8);
    assert.deepEqual(plain(e.map(x => x.combo)), [
        "SUPER + Q", "SUPER + SHIFT + Return", "SUPER + 1", "SUPER + ", "Menu",
        "SUPER + left", "SUPER + mouse:272", "SUPER + S"]);
    assert.ok(e.every(x => x.lineIndex >= 4 && x.variant === "bind"));
});

test("parseLine: exec command, name comment, mouse and dynamic flags", () => {
    const e = B.parse(SAMPLE);
    const term = e.find(x => x.combo === "SUPER + SHIFT + Return");
    assert.equal(term.isExec, true);
    assert.equal(term.cmd, "kitty");
    assert.equal(term.name, "Terminal");
    assert.equal(term.label, "Terminal");
    assert.equal(e.find(x => x.combo === "SUPER + mouse:272").isMouse, true);
    assert.equal(e.find(x => x.combo === "SUPER + ").dynamic, true);
    const close = e.find(x => x.combo === "SUPER + Q");
    assert.equal(close.isExec, false);
    assert.equal(close.dispatcher, "close");
});

test("a command containing escaped quotes and commas round-trips through execCmd", () => {
    const e = B.parse(SAMPLE).find(x => x.combo === "SUPER + S");
    assert.equal(e.cmd, 'sh -c "echo hi, there"');
    assert.equal(B.execDispatch(e.cmd), 'hl.dsp.exec_cmd("sh -c \\"echo hi, there\\"")');
});

test("a '--' inside a quoted command is not read as the name comment", () => {
    const e = B.parseLine('hl.bind("A", hl.dsp.exec_cmd("echo -- not a name"))', 0, { mod: "SUPER", locals: {} });
    assert.equal(e.name, "");
    assert.equal(e.cmd, "echo -- not a name");
});

test("parseLine returns null for non-binds and unbalanced lines", () => {
    const c = { mod: "SUPER", locals: {} };
    assert.equal(B.parseLine("local x = 1", 0, c), null);
    assert.equal(B.parseLine('hl.bind("A", hl.dsp.exec_cmd("x"', 0, c), null);
    assert.equal(B.parseLine('hl.bind("A")', 0, c), null);
});

test("comboToModsKey", () => {
    assert.deepEqual(Object.assign({}, B.comboToModsKey("SUPER + SHIFT + W")), { mods: "SUPER + SHIFT", key: "W" });
    assert.deepEqual(Object.assign({}, B.comboToModsKey("Menu")), { mods: "", key: "Menu" });
    assert.deepEqual(Object.assign({}, B.comboToModsKey("")), { mods: "", key: "" });
});

test("buildLine maps known modifier prefixes back to aliases", () => {
    assert.equal(B.buildLine("D", "SUPER + W"), 'hl.bind(mod .. " + W", D)');
    assert.equal(B.buildLine("D", "SUPER + SHIFT + W"), 'hl.bind(modS .. " + W", D)');
    assert.equal(B.buildLine("D", "ALT + Tab", "Switch"), 'hl.bind("ALT + Tab", D)  -- Switch');
    assert.equal(B.buildLine("D", "Menu"), 'hl.bind("Menu", D)');
});

test("add appends one line and rejects empty input", () => {
    const r = B.add(SAMPLE, "SUPER + K", "foo --bar", "Foo");
    assert.equal(r.ok, true);
    assert.ok(r.text.endsWith('hl.bind(mod .. " + K", hl.dsp.exec_cmd("foo --bar"))  -- Foo\n'));
    assert.equal(r.text.startsWith(SAMPLE), true);
    assert.equal(B.add(SAMPLE, "", "x").ok, false);
    assert.equal(B.add(SAMPLE, "A", "").ok, false);
    assert.equal(B.add("no newline", "A", "x").text, 'no newline\nhl.bind("A", hl.dsp.exec_cmd("x"))\n');
});

test("del removes exactly one line; bad index is refused", () => {
    const i = B.parse(SAMPLE).find(x => x.combo === "SUPER + Q").lineIndex;
    const r = B.del(SAMPLE, i);
    assert.equal(r.ok, true);
    assert.equal(r.text.split("\n").length, SAMPLE.split("\n").length - 1);
    assert.equal(B.del(SAMPLE, 999).ok, false);
    assert.equal(B.del(SAMPLE, -1).ok, false);
});

test("inUse ignores the line being edited", () => {
    const q = B.parse(SAMPLE).find(x => x.combo === "SUPER + Q");
    assert.equal(B.inUse(SAMPLE, "SUPER + Q", -1), true);
    assert.equal(B.inUse(SAMPLE, "SUPER + Q", q.lineIndex), false);
    assert.equal(B.inUse(SAMPLE, "SUPER + F11", -1), false);
});

test("edits only change their own line", () => {
    const lines = SAMPLE.split("\n");
    const term = B.parse(SAMPLE).find(x => x.combo === "SUPER + SHIFT + Return");
    for (const r of [B.rebind(SAMPLE, term.lineIndex, "SUPER + T"),
                     B.editCmd(SAMPLE, term.lineIndex, "alacritty"),
                     B.editName(SAMPLE, term.lineIndex, "Term")]) {
        assert.equal(r.ok, true);
        const out = r.text.split("\n");
        assert.equal(out.length, lines.length);
        out.forEach((l, i) => { if (i !== term.lineIndex) assert.equal(l, lines[i]); });
    }
});

test("rebind / editCmd / editName keep the other fields", () => {
    const i = B.parse(SAMPLE).find(x => x.combo === "SUPER + SHIFT + Return").lineIndex;
    const re = B.parse(B.rebind(SAMPLE, i, "SUPER + T").text).find(x => x.lineIndex === i);
    assert.equal(re.combo, "SUPER + T"); assert.equal(re.cmd, "kitty"); assert.equal(re.name, "Terminal");
    const ec = B.parse(B.editCmd(SAMPLE, i, "alacritty").text).find(x => x.lineIndex === i);
    assert.equal(ec.cmd, "alacritty"); assert.equal(ec.name, "Terminal"); assert.equal(ec.combo, "SUPER + SHIFT + Return");
    const en = B.parse(B.editName(SAMPLE, i, "Term").text).find(x => x.lineIndex === i);
    assert.equal(en.name, "Term"); assert.equal(en.cmd, "kitty");
});

test("editAction: expression, exec and bare dispatcher forms", () => {
    const i = B.parse(SAMPLE).find(x => x.combo === "SUPER + Q").lineIndex;
    const line = r => r.text.split("\n")[i];
    assert.match(line(B.editAction(SAMPLE, i, "hl.dsp.window.float()")), /hl\.dsp\.window\.float\(\)\)$/);
    assert.match(line(B.editAction(SAMPLE, i, "exec firefox")), /exec_cmd\("firefox"\)/);
    assert.match(line(B.editAction(SAMPLE, i, "killactive")), /hl\.dsp\.window\.killactive\(\)/);
});

test("invalid indexes and non-bind lines are refused by every editor", () => {
    for (const fn of [() => B.rebind(SAMPLE, 99, "A"), () => B.editCmd(SAMPLE, 99, "x"),
                      () => B.editName(SAMPLE, 99, "x"), () => B.editAction(SAMPLE, 99, "x"),
                      () => B.rebind(SAMPLE, 0, "A"), () => B.editName(SAMPLE, 0, "x")]) {
        const r = fn();
        assert.equal(r.ok, false);
        assert.equal(r.text, SAMPLE);
    }
});

// ── Option arguments: { repeating = true } / { mouse = true } ────────────────
// Editing a bind must not drop its third argument. Dropping `mouse = true`
// breaks window drag/resize, dropping `repeating = true` stops key repeat.
test("edits keep the trailing options argument", () => {
    const e = B.parse(SAMPLE);
    const rep = e.find(x => x.combo === "SUPER + left").lineIndex;
    const mouse = e.find(x => x.combo === "SUPER + mouse:272").lineIndex;
    for (const [i, opt] of [[rep, "{ repeating = true }"], [mouse, "{ mouse = true }"]]) {
        for (const r of [B.rebind(SAMPLE, i, "SUPER + X"), B.editName(SAMPLE, i, "Named"),
                         B.editAction(SAMPLE, i, "hl.dsp.window.close()")]) {
            assert.ok(r.text.split("\n")[i].includes(opt), `lost ${opt}: ${r.text.split("\n")[i]}`);
        }
    }
});

// ── The real file ────────────────────────────────────────────────────────────
test("real hypr/modules/binds.lua parses; editing any bind never changes its meaning", () => {
    const text = repoFile("hypr/modules/binds.lua");
    const entries = B.parse(text);
    assert.ok(entries.length > 20, "expected the real file to have many binds");
    const ctx = { mod: B.readMod(text), locals: B.readLocals(text) };
    const lines = text.split("\n");
    const squash = s => s.replace(/\s+/g, "");
    for (const e of entries) {
        if (e.dynamic) continue;
        const r = B.editName(text, e.lineIndex, e.name);
        assert.equal(r.ok, true, lines[e.lineIndex]);
        const out = r.text.split("\n");
        const again = B.parseLine(out[e.lineIndex], e.lineIndex, ctx);
        assert.equal(again.combo, e.combo, lines[e.lineIndex]);
        assert.equal(again.dispatcher, e.dispatcher, lines[e.lineIndex]);
        assert.equal(again.cmd, e.cmd, lines[e.lineIndex]);
        // Same arguments, apart from an alias being expanded to its literal value.
        const args = l => B.splitArgs(l.slice(l.indexOf("(") + 1, l.lastIndexOf(")"))).slice(1).map(squash).join("|");
        assert.equal(args(out[e.lineIndex].replace(/\s+--\s.*$/, "")), args(lines[e.lineIndex].replace(/\s+--\s.*$/, "")), lines[e.lineIndex]);
    }
});
