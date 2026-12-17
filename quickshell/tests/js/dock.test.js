// Tests for modules/island/dock/lib/dock.js (the island style's macOS-style dock).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, DOCK } = require("./load");
const D = load("dock.js", DOCK);
const plain = x => JSON.parse(JSON.stringify(x));
const win = (appId, focused) => ({ appId, focused: !!focused });

test("dockItems: pinned apps first in pinned order, then open unpinned apps in first-seen order", () => {
    const items = D.dockItems(["firefox", "kitty"], [win("code"), win("kitty", true), win("code"), win("spotify")]);
    assert.deepEqual(plain(items.map(i => i.appId)), ["firefox", "kitty", "code", "spotify"]);
    assert.deepEqual(plain(items.map(i => i.pinned)), [true, true, false, false]);
    assert.deepEqual(plain(items.map(i => i.running)), [false, true, true, true]);
    assert.deepEqual(plain(items.map(i => i.windows)), [0, 1, 2, 1]);
    assert.deepEqual(plain(items.map(i => i.focused)), [false, true, false, false]);
});

test("dockItems: nothing pinned and nothing open is an empty dock; bad entries are skipped", () => {
    assert.deepEqual(plain(D.dockItems([], [])), []);
    assert.deepEqual(plain(D.dockItems(null, null)), []);
    assert.deepEqual(plain(D.dockItems(["", null, "kitty"], [null, win(""), win("kitty")]).map(i => i.appId)), ["kitty"]);
    assert.deepEqual(plain(D.dockItems(["kitty", "kitty"], []).map(i => i.appId)), ["kitty"]);
});

test("magnify: the icon under the cursor grows most, neighbours less, nothing beyond the range", () => {
    assert.equal(D.magnify(100, 100, 1.8, 120), 1.8);
    assert.ok(Math.abs(D.magnify(100, 160, 1.8, 120) - 1.4) < 1e-9);
    assert.equal(D.magnify(100, 220, 1.8, 120), 1);
    assert.equal(D.magnify(100, 400, 1.8, 120), 1);
    assert.ok(D.magnify(100, 130, 1.8, 120) > D.magnify(100, 170, 1.8, 120));
    assert.equal(D.magnify(100, -1, 1.8, 120), 1);   // pointer not on the dock
});

test("dockReserve: always-show keeps windows clear of the dock; auto-hide reserves nothing", () => {
    assert.equal(D.dockReserve("always", 64, 8), 72);
    assert.equal(D.dockReserve("autohide", 64, 8), 0);
    assert.equal(D.dockReserve("bogus", 64, 8), 0);
});

test("dockShown: always-show is always up; auto-hide shows on the bottom edge or while used", () => {
    assert.equal(D.dockShown("always", false, false), true);
    assert.equal(D.dockShown("autohide", false, false), false);
    assert.equal(D.dockShown("autohide", true, false), true);
    assert.equal(D.dockShown("autohide", false, true), true);
});

test("togglePinned: right-click pins an app at the end, or unpins it; the list is a new array", () => {
    const list = ["firefox"];
    const pinned = D.togglePinned(list, "kitty");
    assert.deepEqual(plain(pinned), ["firefox", "kitty"]);
    assert.deepEqual(plain(list), ["firefox"]);
    assert.deepEqual(plain(D.togglePinned(pinned, "firefox")), ["kitty"]);
    assert.deepEqual(plain(D.togglePinned(null, "kitty")), ["kitty"]);
    assert.deepEqual(plain(D.togglePinned(["a"], "")), ["a"]);
});

test("windowOf: app id and focus from a Hyprland or Niri window", () => {
    // Hyprland (Quickshell.Hyprland toplevel): lastIpcObject.class, activated / address
    assert.deepEqual(plain(D.windowOf({ lastIpcObject: { class: "kitty" }, activated: true }, {}, false)), { appId: "kitty", focused: true });
    assert.deepEqual(plain(D.windowOf({ wayland: { appId: "firefox" }, address: "a1" }, { address: "a1" }, false)), { appId: "firefox", focused: true });
    assert.deepEqual(plain(D.windowOf({ wayland: { appId: "firefox" }, address: "a1" }, { address: "b2" }, false)), { appId: "firefox", focused: false });
    // Niri: app_id, id / is_focused
    assert.deepEqual(plain(D.windowOf({ app_id: "foot", id: 7 }, { id: 7 }, true)), { appId: "foot", focused: true });
    assert.deepEqual(plain(D.windowOf({ app_id: "foot", id: 7, is_focused: false }, { id: 8 }, true)), { appId: "foot", focused: false });
    assert.equal(D.windowOf(null, null, false), null);
    assert.equal(D.windowOf({}, null, false), null);
});

test("iconNames: the desktop entry's icon first, then the app id and its common short forms", () => {
    assert.deepEqual(plain(D.iconNames("com.microsoft.VSCode", "vscode")), ["vscode", "com.microsoft.VSCode", "com.microsoft.vscode", "VSCode", "vscode"].filter((v, i, a) => a.indexOf(v) === i));
    assert.deepEqual(plain(D.iconNames("kitty", "")), ["kitty"]);
    assert.deepEqual(plain(D.iconNames("Brave-browser", null)), ["Brave-browser", "brave-browser"]);
    assert.deepEqual(plain(D.iconNames("", "")), []);
});
