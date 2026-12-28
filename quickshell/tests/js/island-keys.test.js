// Tests for modules/island/lib/keys.js (which island tab a pill-screen request opens in island style).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const K = load("keys.js", ISLAND);

test("pill screens with an island version open that tab", () => {
    assert.equal(K.islandTabFor("clipboard"), "clipboard");
    assert.equal(K.islandTabFor("calendar"), "calendar");
    assert.equal(K.islandTabFor("media"), "media");
    assert.equal(K.islandTabFor("sysmon"), "stats");
    assert.equal(K.islandTabFor("settings"), "settings");
    assert.equal(K.islandTabFor("link"), "overview");
    assert.equal(K.islandTabFor("bluetooth"), "overview");
    assert.equal(K.islandTabFor("battery"), "overview");
});

test("pill screens without an island tab open no tab (launcher and wallpaper have their own window)", () => {
    for (const s of ["power", "mixer", "recorder", "keybinds", "backups", "updates",
                     "panels", "alttab", "masteraudio", "appearance", "", undefined, null])
        assert.equal(K.islandTabFor(s), "");
});

test("launcherPaneFor: the launcher and wallpaper keys open their own full-screen page", () => {
    assert.equal(K.launcherPaneFor("launcher"), "apps");
    assert.equal(K.launcherPaneFor("wallpaper"), "walls");
    for (const s of ["clipboard", "settings", "power", "", undefined])
        assert.equal(K.launcherPaneFor(s), "");
    // the Mac style has the launcher, not the wallpaper picker
    assert.equal(K.launcherPaneFor("launcher", "mac"), "apps");
    assert.equal(K.launcherPaneFor("wallpaper", "mac"), "");
});
