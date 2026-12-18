// Tests for modules/island/lib/lyrics.js (picking lyrics from lrclib.net search results).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const L = load("lyrics.js", ISLAND);

test("pickSynced: the synced result closest in length (Spotify's length can differ from lrclib's)", () => {
    const results = [
        { duration: 184, syncedLyrics: "[00:01.00] close" },
        { duration: 191, syncedLyrics: "[00:01.00] far" },
        { duration: 183, syncedLyrics: null, plainLyrics: "plain only" }
    ];
    assert.equal(L.pickSynced(results, 182.8), "[00:01.00] close");
});

test("pickSynced: nothing synced, nothing close enough, or bad input gives no lyrics", () => {
    assert.equal(L.pickSynced([{ duration: 180, syncedLyrics: "" }], 180), "");
    assert.equal(L.pickSynced([{ duration: 300, syncedLyrics: "[00:01.00] x" }], 180), "");
    assert.equal(L.pickSynced([], 180), "");
    assert.equal(L.pickSynced(null, 180), "");
});

test("pickSynced: without a known length, the first synced result", () => {
    assert.equal(L.pickSynced([{ duration: 10, syncedLyrics: "" }, { duration: 999, syncedLyrics: "[00:01.00] y" }], 0), "[00:01.00] y");
});
