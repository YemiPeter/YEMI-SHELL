// Tests for modules/pill/lib/binds-niri.js (the Niri KDL keybind parser/editor).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, repoFile } = require("./load");
const N = load("binds-niri.js");
const plain = x => JSON.parse(JSON.stringify(x));

const SAMPLE = [
    "binds {",
    "    // ── Apps ──────────────────────────",
    "    // Terminal",
    '    Mod+Return { spawn "kitty"; }',
    '    Mod+T { spawn "ghostty"; }      // Terminal (ghostty)',
    "    // TODO: revisit",
    "    // Launcher",
    '    Mod+Space repeat=false { spawn "qs" "ipc" "call" "pill" "launcher"; }',
    "    Mod+1 { focus-workspace 1; }",
    '    // Mod+M { maximize-window-to-edges; }',
    '    XF86AudioMute allow-when-locked=true { spawn "wpctl" "set-mute" "@DEFAULT_AUDIO_SINK@" "toggle"; }',
    "}",
    ""
].join("\n");

const entry = (combo) => N.parse(SAMPLE).find(e => e.combo === combo);

test("parseBindLine: combo, flags, action, args, trailing comment", () => {
    const e = N.parseBindLine('    Mod+X allow-when-locked=true repeat=false { spawn "bash" "-c" "x"; }  // hi');
    assert.equal(e.combo, "Mod+X");
    assert.deepEqual(plain(e.flags), ["allow-when-locked=true", "repeat=false"]);
    assert.equal(e.action, "spawn");
    assert.equal(e.args, '"bash" "-c" "x"');
    assert.equal(e.trailing, "  // hi");
});

test("parseBindLine skips blanks, comments, braces and commented-out binds", () => {
    for (const l of ["", "   ", "// Mod+M { x; }", "binds {", "}", "    // note"])
        assert.equal(N.parseBindLine(l), null, JSON.stringify(l));
});

test("parseBindLine handles a combo with spaces around +", () => {
    assert.equal(N.parseBindLine("    Mod + Shift + W { close-window; }").combo, "Mod + Shift + W");
});

test("parse: finds the real binds only", () => {
    const e = N.parse(SAMPLE);
    assert.deepEqual(plain(e.map(x => x.combo)), ["Mod+Return", "Mod+T", "Mod+Space", "Mod+1", "XF86AudioMute"]);
});

test("name comes from the nearest comment above, skipping TODO and stopping at headers", () => {
    assert.equal(entry("Mod+Return").name, "Terminal");     // header line above it is ignored
    assert.equal(entry("Mod+Space").name, "Launcher");      // TODO line skipped, nearest real name wins
    assert.equal(entry("Mod+T").name, "");                  // an inline trailing comment is not a name
    assert.equal(entry("Mod+1").name, "");                  // no comment directly above
});

test("label falls back to a derived label when there is no name", () => {
    assert.equal(entry("Mod+Return").label, "Terminal");
    assert.ok(entry("Mod+1").label.length > 0);
    assert.ok(entry("Mod+T").label.length > 0);
});

test("rebind changes only the combo and keeps flags, args and trailing comment", () => {
    const t = entry("Mod+T");
    const r = N.rebind(SAMPLE, t.lineIndex, "Mod+Shift+T");
    assert.equal(r.ok, true);
    assert.equal(r.text.split("\n")[t.lineIndex], '    Mod+Shift+T { spawn "ghostty"; }      // Terminal (ghostty)');
    const sp = entry("Mod+Space");
    assert.match(N.rebind(SAMPLE, sp.lineIndex, "Mod+D").text.split("\n")[sp.lineIndex], /^ {4}Mod\+D repeat=false \{ spawn "qs"/);
});

test("editCmd and editAction keep the trailing comment and flags", () => {
    const t = entry("Mod+T");
    assert.match(N.editCmd(SAMPLE, t.lineIndex, '"alacritty"').text.split("\n")[t.lineIndex], /\{ spawn "alacritty"; \}.*\/\/ Terminal \(ghostty\)$/);
    assert.match(N.editAction(SAMPLE, t.lineIndex, 'spawn "foot"').text.split("\n")[t.lineIndex], /\{ spawn "foot"; \}.*\/\/ Terminal \(ghostty\)$/);
    const m = entry("XF86AudioMute");
    assert.match(N.editCmd(SAMPLE, m.lineIndex, '"true"').text.split("\n")[m.lineIndex], /allow-when-locked=true \{ spawn "true"; \}/);
});

test("edits change only their own line", () => {
    const lines = SAMPLE.split("\n");
    const e = entry("Mod+Space");
    for (const r of [N.rebind(SAMPLE, e.lineIndex, "Mod+D"), N.editCmd(SAMPLE, e.lineIndex, '"x"')]) {
        const out = r.text.split("\n");
        assert.equal(out.length, lines.length);
        out.forEach((l, i) => { if (i !== e.lineIndex) assert.equal(l, lines[i]); });
    }
});

test("editName replaces an existing name, inserts when missing, clears on empty", () => {
    const ret = entry("Mod+Return");
    assert.equal(N.editName(SAMPLE, ret.lineIndex, "Shell").text.split("\n")[ret.lineIndex - 1], "    // Shell");

    const w = entry("Mod+1");
    const ins = N.editName(SAMPLE, w.lineIndex, "Workspace one");
    assert.equal(ins.text.split("\n").length, SAMPLE.split("\n").length + 1);
    assert.equal(ins.text.split("\n")[w.lineIndex], "    // Workspace one");

    // Clearing a name that exists removes just that comment line...
    const cleared = N.editName(SAMPLE, ret.lineIndex, "  ");
    assert.equal(cleared.text.split("\n").length, SAMPLE.split("\n").length - 1);
    // ...and clearing one that does not exist is a no-op, never an empty "// " line.
    assert.equal(N.editName(SAMPLE, w.lineIndex, "").text, SAMPLE);
    assert.equal(N.editName(SAMPLE, w.lineIndex, null).text, SAMPLE);
});

test("del removes the bind and its single-line name comment", () => {
    const ret = entry("Mod+Return");
    const out = N.del(SAMPLE, ret.lineIndex).text.split("\n");
    assert.equal(out.length, SAMPLE.split("\n").length - 2);
    assert.ok(!out.some(l => l.includes("Mod+Return")) && !out.some(l => l.trim() === "// Terminal"));
    // A bind with no name comment loses only itself.
    const w = entry("Mod+1");
    assert.equal(N.del(SAMPLE, w.lineIndex).text.split("\n").length, SAMPLE.split("\n").length - 1);
});

test("add appends a spawn bind with a name comment above it", () => {
    const r = N.add(SAMPLE, "Mod+K", '"foo"', "Foo");
    assert.equal(r.ok, true);
    const e = N.parse(r.text).find(x => x.combo === "Mod+K");
    assert.ok(e);
    assert.equal(e.name, "Foo");
    assert.equal(N.add(SAMPLE, "", '"x"').ok, false);
    assert.equal(N.add(SAMPLE, "A", "").ok, false);
});

test("add inserts INSIDE the binds block, indented, not after its closing brace", () => {
    const out = N.add(SAMPLE, "Mod+K", '"foo"', "Foo").text.split("\n");
    const bind = out.findIndex(l => l.includes("Mod+K"));
    const closing = out.lastIndexOf("}");
    assert.ok(bind > 0 && bind < closing, "bind must come before the closing brace");
    assert.equal(out[bind - 1], "    // Foo");
    assert.match(out[bind], /^ {4}Mod\+K \{ spawn "foo"; \}$/);
    assert.equal(out.slice(closing).join("\n"), "}\n");
    // A file with no block still gets the bind appended.
    assert.equal(N.add("", "A", '"x"').text, 'A { spawn "x"; }\n');
});

test("every editor refuses a bad index or a non-bind line, leaving the text alone", () => {
    for (const fn of [() => N.rebind(SAMPLE, 999, "A"), () => N.editCmd(SAMPLE, 999, "x"), () => N.editName(SAMPLE, 999, "x"),
                      () => N.editAction(SAMPLE, 999, "x"), () => N.del(SAMPLE, 999),
                      () => N.rebind(SAMPLE, 0, "A"), () => N.editCmd(SAMPLE, 0, "x"), () => N.del(SAMPLE, 0)]) {
        const r = fn();
        assert.equal(r.ok, false);
        assert.equal(r.text, SAMPLE);
    }
});

// ── The real file ────────────────────────────────────────────────────────────
// Rebuilt lines drop the column-alignment padding between key and `{`; the
// indentation and everything else must be identical.
const squash = t => t.split("\n").map(l => { const ind = l.match(/^\s*/)[0]; return ind + l.slice(ind.length).replace(/[ \t]+/g, " "); }).join("\n");

test("real niri/config.d/70-binds.kdl: a no-op edit changes nothing but alignment padding", () => {
    const text = repoFile("niri/config.d/70-binds.kdl");
    const entries = N.parse(text);
    assert.ok(entries.length > 40, "expected many binds");
    for (const e of entries) {
        for (const r of [N.rebind(text, e.lineIndex, e.combo), N.editName(text, e.lineIndex, e.name)]) {
            assert.equal(r.ok, true, e.combo);
            assert.equal(squash(r.text), squash(text), `${e.combo} changed`);
        }
    }
});
