// The apps that are open (services/runningapps.js) and how many the bar shows (qi/yemi/bar/bar.js).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const R = load("runningapps.js", path.resolve(__dirname, "../../services"));
const B = load("bar.js", path.resolve(__dirname, "../../qi/yemi/bar"));
const eq = (a, b) => assert.deepStrictEqual(JSON.parse(JSON.stringify(a)), b);
const hypr = (cls, ws, address, activated) => ({ wayland: { appId: cls }, workspace: { id: ws }, address, activated: !!activated });
const spaces = [{ id: 1 }, { id: 2 }, { id: 3 }, { id: -98 }];

test("one entry an app, in the order of the workspaces, hidden ones last", () => {
    const l = R.group([hypr("mail", -98, "a"), hypr("kitty", 3, "b"), hypr("firefox", 2, "c"), hypr("kitty", 1, "d"), hypr("files", 2, "e")], null, spaces, false);
    eq(l.map(a => [a.appId, a.toplevels.length]), [["kitty", 2], ["firefox", 1], ["files", 1], ["mail", 1]]);
});
test("using another app moves nothing, and only one is in use", () => {
    const of = n => R.group([hypr("a", 1, "1", n === 0), hypr("b", 1, "2", n === 1), hypr("c", 1, "3", n === 2)], { address: String(n + 1) }, spaces, false);
    for (const n of [0, 1, 2]) { eq(of(n).map(a => a.appId), ["a", "b", "c"]); eq(of(n).map(a => a.focused), [0, 1, 2].map(i => i === n)); }
    eq(R.group([hypr("a", 1, "1")], null, spaces, false)[0].focused, false);
});
test("a window without a name is left out; the class is taken from wherever it is", () => {
    eq(R.group([null, {}, { lastIpcObject: { class: "x", workspace: { id: 2 } } }, { app_id: "n", workspace_id: 7 }, { appId: "q" }], null, [{ id: 7, idx: 1 }, { id: 2 }], true).map(a => a.appId), ["n", "x", "q"]);
});
test("a press goes to the first window, and from there to the next and round", () => {
    const w = [hypr("k", 1, "1"), hypr("k", 2, "2"), hypr("k", 3, "3")], app = { toplevels: w };
    assert.strictEqual(R.target(app, { address: "9" }, false), w[0]);
    assert.strictEqual(R.target(app, { address: "1" }, false), w[1]);
    assert.strictEqual(R.target(app, { address: "3" }, false), w[0]);
    assert.strictEqual(R.target(null, null, false), null);
    const n = [{ id: 1 }, { id: 2, is_focused: true }];
    assert.strictEqual(R.target({ toplevels: n }, { id: 2 }, true), n[0]);
});
test("the bar shows what fits, always with the app in use", () => {
    const ids = [..."abcdefghij"], w = n => 8 + 32 * n - 2;
    eq(B.fit(ids, "a", w(10), false), { show: ids, rest: [] });
    eq(B.fit(ids, "a", w(10) - 1, false), { show: [..."abcdefgh"], rest: ["i", "j"] });
    eq(B.fit(ids, "j", w(5), false), { show: [..."abcj"], rest: [..."defghi"] });
    eq(B.fit(ids, "a", w(10), true).show.length, 4);          // a name takes the place of four and a bit
    eq(B.fit(ids, "", 0, true).show, ["a"]);
    // the strip never reaches the island: 8 around, the icons, the number, the longest name
    for (const s of [1280, 1366, 1920, 2560]) { const f = B.fit(Array.from({ length: 90 }, (_, i) => "x" + i), "x0", B.room(s), true); assert.ok(8 + 32 * (f.show.length + 1) - 2 + B.NAME + 16 <= s / 2 - 330 - 12); }
});

test("just after the shell starts Hyprland has not said which window is in use: the window's own word counts", () => {
    const win = (address, appId, activated) => ({ address, activated: false, wayland: { appId, activated }, workspace: { id: 1 } });
    const tls = [win("a", "web", false), win("b", "term", true), win("c", "term", false)], ws = [{ id: 1 }];
    const use = active => R.group(tls, active, ws, false).filter(a => a.focused).map(a => a.appId);
    assert.deepStrictEqual(Array.from(use(null)), ["term"]);
    assert.deepStrictEqual(Array.from(use(tls[0])), ["web"]);                                   // once it has, that is the answer
    assert.strictEqual(R.target({ toplevels: [tls[1], tls[2]] }, null, false).address, "c");    // a press on the app in use: its next window
    tls[1].wayland.activated = false;
    assert.deepStrictEqual(Array.from(use(null)), []);                                          // an empty workspace
});
