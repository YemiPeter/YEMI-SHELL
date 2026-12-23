// The island's Droppy-style music card (qi/yemi/notchmusic/notchmusic.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchmusic/notchmusic.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.M={RADIUS,CARD_W,CARD_H,CARD_SQ,lineOpacity,LYRICS_W,OUTPUT_ROW,PAD,size,timeText,remainText,favKey,isFav,toggleFav,sinkName,outputs,lyricIndex};", C);
const M = C.M;
const J = v => JSON.parse(JSON.stringify(v));

test("size: the card, plus the output list and the lyrics panel", () => {
    assert.deepStrictEqual(J(M.size(1, false, false, 0)), { width: M.CARD_W + 2 * M.PAD, height: M.CARD_H + 2 * M.PAD });
    const out = M.size(1, true, false, 2);
    assert.strictEqual(out.height, M.CARD_H + 2 * M.PAD + 2 * M.OUTPUT_ROW);
    assert.strictEqual(M.size(1, true, false, 9).height, M.CARD_H + 2 * M.PAD + 4 * M.OUTPUT_ROW); // at most 4 rows
    assert.strictEqual(M.size(1, true, false, 0).height, M.CARD_H + 2 * M.PAD + M.OUTPUT_ROW); // "no outputs" row
    assert.strictEqual(M.size(1, false, true, 0).width, M.CARD_SQ + M.LYRICS_W + 2 * M.PAD);
    assert.strictEqual(M.size(1, false, true, 0).height, M.CARD_H + 2 * M.PAD); // same height, only wider
    assert.strictEqual(M.size(1, true, true, 3).height, M.CARD_H + 2 * M.PAD); // lyrics hide the speakers
    assert.strictEqual(M.size(1.25, false, false, 0).width, Math.round((M.CARD_W + 2 * M.PAD) * 1.25));
    assert.strictEqual(M.size(undefined, false, false, 0).width, M.CARD_W + 2 * M.PAD);
});

test("times: elapsed, and the minus remaining", () => {
    assert.strictEqual(M.timeText(151.9), "2:31");
    assert.strictEqual(M.timeText(-3), "0:00");
    assert.strictEqual(M.timeText(3725), "62:05");
    assert.strictEqual(M.remainText(151, 234), "-1:23");
    assert.strictEqual(M.remainText(10, 0), "--:--");
    assert.strictEqual(M.remainText(300, 234), "-0:00");
});

test("favourites: keyed by title and artist, toggled on and off", () => {
    const k = M.favKey("On Melancholy Hill", "Gorillaz");
    assert.strictEqual(k, "gorillaz|on melancholy hill");
    assert.strictEqual(M.favKey(" On Melancholy Hill ", "GORILLAZ"), k);
    assert.strictEqual(M.favKey("", "x"), "");
    let list = M.toggleFav([], k);
    assert.ok(M.isFav(list, k));
    list = M.toggleFav(list, k);
    assert.ok(!M.isFav(list, k));
    assert.deepStrictEqual(J(M.toggleFav(["a"], "")), ["a"]);
    assert.ok(!M.isFav(["a"], ""));
});

test("outputs: real speakers only, named by description, the default first", () => {
    const nodes = [
        { id: 1, isStream: true, isSink: true, audio: {}, name: "firefox" },
        { id: 2, isStream: false, isSink: true, audio: {}, name: "alsa_output.hdmi", description: "HDMI / DisplayPort" },
        { id: 3, isStream: false, isSink: true, audio: {}, name: "alsa_output.analog", nickname: "Speakers" },
        { id: 4, isStream: false, isSink: false, audio: {}, name: "alsa_input.mic" },
        { id: 5, isStream: false, isSink: true, audio: null, name: "midi" },
        { id: 6, isStream: false, isSink: true, audio: {}, name: "output.qi-send-x" }
    ];
    const list = M.outputs(nodes, nodes[2]);
    assert.deepStrictEqual(list.map(n => n.id), [3, 2]);
    assert.strictEqual(M.sinkName(nodes[1]), "HDMI / DisplayPort");
    assert.strictEqual(M.sinkName(nodes[2]), "Speakers");
    assert.strictEqual(M.sinkName({ name: "raw" }), "raw");
    assert.strictEqual(M.sinkName(null), "");
});

test("lyrics: the line being sung", () => {
    const lines = [{ t: 0 }, { t: 5 }, { t: 9 }];
    assert.strictEqual(M.lyricIndex(lines, true, 6), 1);
    assert.strictEqual(M.lyricIndex(lines, true, 4.95), 1); // a tenth of a second early
    assert.strictEqual(M.lyricIndex(lines, true, 30), 2);
    assert.strictEqual(M.lyricIndex(lines, false, 6), -1);
    assert.strictEqual(M.lyricIndex([], true, 6), -1);
});

test("lyrics fade around the line being sung", () => {
    assert.strictEqual(M.lineOpacity(4, 4), 1);
    assert.strictEqual(M.lineOpacity(3, 4), 0.35);
    assert.strictEqual(M.lineOpacity(6, 4), 0.15);
    assert.strictEqual(M.lineOpacity(9, 4), 0);
    assert.strictEqual(M.lineOpacity(0, -1), 1);
    assert.strictEqual(M.lineOpacity(1, -1), 0.35);
});

test("the card is a little roomier than the Quickintosh player (420 x 162): 444 x 172, corners 32", () => {
    assert.deepStrictEqual(J(M.size(1, false, false, 0)), { width: 444, height: 172 });
    assert.strictEqual(M.RADIUS, 32);
});
