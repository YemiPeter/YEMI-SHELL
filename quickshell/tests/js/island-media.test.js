// Tests for modules/island/lib/media.js (what the media card's bottom row shows).
const test = require("node:test");
const assert = require("node:assert/strict");
const { load, ISLAND } = require("./load");
const M = load("media.js", ISLAND);

test("bottomRow: the lyric at rest when the song has lyrics; volume on hover or without lyrics", () => {
    assert.equal(M.bottomRow(false, true), "lyric");
    assert.equal(M.bottomRow(true, true), "volume");
    assert.equal(M.bottomRow(false, false), "volume");
    assert.equal(M.bottomRow(true, false), "volume");
});

test("lyricText: the line being sung; a note in a blank stretch; nothing before lyrics exist", () => {
    assert.equal(M.lyricText([{ time: 0, text: "hello" }], 0), "hello");
    assert.equal(M.lyricText([{ time: 0, text: "" }], 0), "\u266A");
    assert.equal(M.lyricText([{ time: 5, text: "later" }], -1), "\u266A");
    assert.equal(M.lyricText([], -1), "");
    assert.equal(M.lyricText(null, -1), "");
});
