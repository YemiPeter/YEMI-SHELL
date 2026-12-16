// Tests for modules/altswitcher/altwindows.js (window ordering and walking).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ALT } = require("./load");
const A = load("altwindows.js", ALT);
const plain = x => JSON.parse(JSON.stringify(x));

// Hyprland-shaped and niri-shaped toplevels
const hypr = (addr, cls, title, ws, fh) => ({ address: addr, title, workspace: { id: ws }, lastIpcObject: { class: cls, focusHistoryID: fh } });
const niri = (id, app, title, ws) => ({ id, app_id: app, title, workspace_id: ws });

test("censusKey / focusKey: 0x prefix stripped, lowercased, one string for both sources", () => {
    assert.equal(A.censusKey("0xABCDEF"), "abcdef");
    assert.equal(A.censusKey(null), "");
    assert.equal(A.focusKey({ address: "0x1F" }), "1f");
    assert.equal(A.focusKey({ id: 42 }), "42");
    assert.equal(A.focusKey({ address: "0x1f" }), A.focusKey({ address: "1F" }));
});

test("normalizeWindow maps both compositor shapes onto one row", () => {
    assert.deepEqual(plain(A.normalizeWindow(hypr("0xA1", "kitty", "t", 3, 0))),
        { key: "a1", id: "0xA1", address: "0xA1", app: "kitty", title: "t", wsId: 3 });
    assert.deepEqual(plain(A.normalizeWindow(niri(7, "foot", "x", 2))),
        { key: "7", id: 7, address: null, app: "foot", title: "x", wsId: 2 });
    assert.equal(A.normalizeWindow(null), null);
    assert.equal(A.normalizeWindow({ address: "0x1" }).app, "");          // nothing known
    const ipcOnly = A.normalizeWindow({ address: "0x2", lastIpcObject: { initialClass: "IC", title: "T", workspace: { id: 9 } } });
    assert.deepEqual([ipcOnly.app, ipcOnly.title, ipcOnly.wsId], ["IC", "T", 9]);
});

test("mruOrder: seen-focused first, then compositor history rank, then list position", () => {
    const raw = [hypr("0x1", "a", "", 1, 2), hypr("0x2", "b", "", 1, 0), hypr("0x3", "c", "", 1, 1)];
    assert.deepEqual(plain(A.mruOrder(raw, [])), ["2", "3", "1"]);                    // by focusHistoryID
    assert.deepEqual(plain(A.mruOrder(raw, ["1"])), ["1", "2", "3"]);                 // event-tracked beats history
    assert.deepEqual(plain(A.mruOrder(raw, ["9", "3", "3", "1"])), ["3", "1", "2"]);  // dead keys and duplicates ignored
    const n = [niri(5, "x", "", 1), niri(6, "y", "", 1)];
    assert.deepEqual(plain(A.mruOrder(n, [])), ["5", "6"]);                           // no history data: raw order
    assert.deepEqual(plain(A.mruOrder(null, null)), []);
});

test("mruOrder: windows without history queue behind ones that have it", () => {
    const raw = [niri(1, "x", "", 1), hypr("0x2", "b", "", 1, 5)];
    assert.deepEqual(plain(A.mruOrder(raw, [])), ["2", "1"]);
});

test("buildWindows sorts by the MRU keys, with position then app name as tiebreaks", () => {
    const raw = [hypr("0x1", "kitty", "", 1), hypr("0x2", "brave", "", 1), hypr("0x3", "code", "", 1)];
    assert.deepEqual(plain(A.buildWindows(raw, ["3", "1", "2"], null).map(w => w.app)), ["code", "kitty", "brave"]);
    // unknown to the MRU list: queue behind known ones, in raw list order
    assert.deepEqual(plain(A.buildWindows(raw, ["2"], null).map(w => w.app)), ["brave", "kitty", "code"]);
    // same key twice: the later list position wins, never throws
    assert.equal(A.buildWindows([hypr("0x1", "a", "", 1), hypr("0x1", "b", "", 1)], [], null).length, 2);
    assert.deepEqual(plain(A.buildWindows(null, null, null)), []);
});

test("buildWindows drops ghost windows once a census is known, and fails open before", () => {
    const raw = [hypr("0x1", "live", "", 1), hypr("0x2", "ghost", "", 1)];
    assert.deepEqual(plain(A.buildWindows(raw, [], { "1": true }).map(w => w.app)), ["live"]);
    assert.equal(A.buildWindows(raw, [], null).length, 2);          // census unknown: show everything
    assert.equal(A.buildWindows(raw, [], undefined).length, 2);
    assert.equal(A.buildWindows(raw, [], {}).length, 0);            // census says nothing is alive
});

test("promoteFocus moves a key to the front without duplicating it", () => {
    assert.deepEqual(plain(A.promoteFocus(["a", "b", "c"], "c")), ["c", "a", "b"]);
    assert.deepEqual(plain(A.promoteFocus(["a"], "z")), ["z", "a"]);
    assert.deepEqual(plain(A.promoteFocus(null, "a")), ["a"]);
});

test("stepIndex wraps both ways and survives an empty list", () => {
    assert.equal(A.stepIndex(0, 5, 1), 1);
    assert.equal(A.stepIndex(4, 5, 1), 0);
    assert.equal(A.stepIndex(0, 5, -1), 4);
    assert.equal(A.stepIndex(0, 1, 1), 0);
    assert.equal(A.stepIndex(0, 0, 1), 0);
});

test("noUiStart: first press skips the window you are on", () => {
    assert.equal(A.noUiStart(5, 1), 1);
    assert.equal(A.noUiStart(5, -1), 4);
    assert.equal(A.noUiStart(1, 1), 0);
    assert.equal(A.noUiStart(1, -1), 0);
    assert.equal(A.noUiStart(0, 1), 0);
});

test("classifyFocus tells our own steps from the user's", () => {
    const st = { runActive: true, targetKey: "t", selfFocusKeys: ["s"], runKeys: ["t", "s", "m"] };
    assert.equal(A.classifyFocus("t", st), "target");
    assert.equal(A.classifyFocus("s", st), "self");
    assert.equal(A.classifyFocus("m", st), "member");
    assert.equal(A.classifyFocus("x", st), "external");
    assert.equal(A.classifyFocus("x", { runActive: false }), "none");
    assert.equal(A.classifyFocus("t", { runActive: true, targetKey: "t" }), "target");   // missing arrays tolerated
    assert.equal(A.classifyFocus("q", { runActive: true, targetKey: "t" }), "external");
});

test("pruneRun keeps the cursor on the same window when it survives", () => {
    const run = [{ key: "a" }, { key: "b" }, { key: "c" }, { key: "d" }];
    const r = A.pruneRun(run, { a: true, c: true, d: true }, 2);      // b died, cursor on c
    assert.deepEqual(plain(r.items.map(w => w.key)), ["a", "c", "d"]);
    assert.equal(r.index, 1);
    assert.equal(r.changed, true);
});

test("pruneRun clamps the cursor when its window died, and handles an all-dead run", () => {
    const run = [{ key: "a" }, { key: "b" }, { key: "c" }];
    assert.equal(A.pruneRun(run, { a: true }, 2).index, 0);           // cursor window gone: clamp to last
    assert.equal(A.pruneRun(run, { a: true, c: true }, 1).index, 1);  // b died: min(1, 1)
    const none = A.pruneRun(run, {}, 1);
    assert.deepEqual([none.items.length, none.index, none.changed], [0, 0, true]);
});

test("pruneRun changes nothing without a census or when everyone is alive", () => {
    const run = [{ key: "a" }, { key: "b" }];
    for (const live of [null, undefined, { a: true, b: true }]) {
        const r = A.pruneRun(run, live, 1);
        assert.equal(r.changed, false);
        assert.equal(r.items, run);
        assert.equal(r.index, 1);
    }
});

test("appLabel: reverse-DNS ids shed their domain (the real class names on this machine)", () => {
    const cases = {
        "com.mitchellh.ghostty": "Ghostty", "com.anthropic.Claude": "Claude", "org.telegram.desktop": "Telegram",
        "org.kde.dolphin": "Dolphin", "org.gnome.Nautilus": "Nautilus", "org.pulseaudio.pavucontrol": "Pavucontrol",
        "page.kramo.Cartridges": "Cartridges", "org.kde.kate": "Kate"
    };
    for (const [id, label] of Object.entries(cases))
        assert.equal(A.appLabel(id), label, id);
});

test("appLabel: plain ids are title-cased as before, empty ids say Window", () => {
    assert.equal(A.appLabel("brave-browser"), "Brave Browser");
    assert.equal(A.appLabel("kitty"), "Kitty");
    assert.equal(A.appLabel("Code"), "Code");
    assert.equal(A.appLabel("xdg_desktop-portal"), "Xdg Desktop Portal");
    assert.equal(A.appLabel("firefox.desktop"), "Firefox Desktop");      // two segments, no domain first: kept
    assert.equal(A.appLabel("org.quickshell"), "Quickshell");            // two-part reverse-DNS
    assert.equal(A.appLabel("io.github"), "Github");
    assert.equal(A.appLabel(""), "Window");
    assert.equal(A.appLabel(null), "Window");
});

test("appLabel: a desktop entry's own name always wins (first letter capitalised)", () => {
    assert.equal(A.appLabel("com.mitchellh.ghostty", "Ghostty Terminal"), "Ghostty Terminal");
    assert.equal(A.appLabel("kitty", "kitty"), "Kitty");          // first letter capitalised
    assert.equal(A.appLabel("x", "VLC media player"), "VLC media player");
    assert.equal(A.appLabel("kitty", ""), "Kitty");
    assert.equal(A.appLabel("", "Name"), "Window");                      // no id: nothing to label
});
