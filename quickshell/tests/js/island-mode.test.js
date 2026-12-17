// Tests for modules/island/lib/mode.js (what the island shows right now).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const M = load("mode.js", ISLAND);

const base = { surfaceOpen: false, expanded: false, fullscreen: false, notificationQueued: false, activityKind: null, mediaAlwaysShown: false, playing: false };
const m = o => M.islandMode({ ...base, ...o });

test("expanded wins, even in fullscreen", () => {
    assert.equal(m({ expanded: true, fullscreen: true }), "expanded");
    assert.equal(m({ expanded: true, activityKind: "notification" }), "expanded");
});
test("fullscreen hides the island; only a queued notification passes", () => {
    assert.equal(m({ fullscreen: true }), "hidden");
    assert.equal(m({ fullscreen: true, activityKind: "alert", playing: true, mediaAlwaysShown: true }), "hidden");
    assert.equal(m({ fullscreen: true, notificationQueued: true }), "notification");
});
test("activity kinds", () => {
    assert.equal(m({ activityKind: "notification" }), "notification");
    assert.equal(m({ activityKind: "nowPlaying" }), "media");
    assert.equal(m({ activityKind: "claude" }), "claude");
    assert.equal(m({ activityKind: "volume" }), "alert");
    assert.equal(m({ activityKind: "volume", playing: true, mediaAlwaysShown: true }), "alert");
});
test("idle and media", () => {
    assert.equal(m({}), "idle");
    assert.equal(m({ playing: true }), "idle");
    assert.equal(m({ mediaAlwaysShown: true }), "idle");
    assert.equal(m({ playing: true, mediaAlwaysShown: true }), "media");
});

test("a pill surface open on this monitor (Settings, launcher...) hides the island", () => {
    assert.equal(m({ surfaceOpen: true }), "hidden");
    assert.equal(m({ surfaceOpen: true, expanded: true }), "hidden");
    assert.equal(m({ surfaceOpen: true, activityKind: "notification", notificationQueued: true }), "hidden");
});
