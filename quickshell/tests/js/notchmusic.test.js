// The island's Droppy-style music card (qi/yemi/notchmusic/notchmusic.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchmusic/notchmusic.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.M={IDLE_EXTRA,LOOKS,look,RADIUS,CARD_W,CARD_H,IN,GAP,ART,CTRL_W,CARD_SQ,lineOpacity,LYRICS_W,OUTPUT_ROW,VOLUME_ROW,MAX_ROWS,PAD,size,outputRows,isIdle,scrollDistance,scrollMs,timeText,remainText,sinkName,outputs,lyricIndex,nextPlayer,playerName};", C);
const M = C.M;
const J = v => JSON.parse(JSON.stringify(v));

test("size: the artwork card and the player card, plus the speakers, or the lyrics", () => {
    const card = M.CARD_H + 2 * M.IN, base = card + 2 * M.PAD;
    const wide = M.ART + M.GAP + M.CTRL_W + 2 * M.IN + 2 * M.PAD;
    assert.deepStrictEqual(J(M.size(1, false, false, 0)), { width: wide, height: base });
    assert.strictEqual(M.ART, card);                                   // the artwork is square, as tall as the player
    assert.strictEqual(M.size(1, true, false, 2).height, base + M.VOLUME_ROW + 2 * M.OUTPUT_ROW);
    assert.strictEqual(M.size(1, true, false, 9).height, base + M.VOLUME_ROW + 4 * M.OUTPUT_ROW); // 4 shown, the rest scroll
    assert.strictEqual(M.size(1, true, false, 0).height, base + M.VOLUME_ROW + M.OUTPUT_ROW); // "no speakers" row
    // the lyrics: the artwork steps aside, the player squeezes beside the lyrics panel
    assert.strictEqual(M.size(1, false, true, 0).width, M.CARD_SQ + 2 * M.IN + M.LYRICS_W + 2 * M.PAD);
    assert.strictEqual(M.size(1, false, true, 0).height, base);
    assert.strictEqual(M.size(1, true, true, 3).height, base); // lyrics hide the speakers
    assert.strictEqual(M.size(1.25, false, false, 0).width, Math.round(wide * 1.25));
    assert.strictEqual(M.size(undefined, false, false, 0).width, wide);
});

test("speaker rows: one to four", () => {
    assert.strictEqual(M.outputRows(0), 1);
    assert.strictEqual(M.outputRows(3), 3);
    assert.strictEqual(M.outputRows(12), M.MAX_ROWS);
    assert.strictEqual(M.MAX_ROWS, 4);
});

test("idle: no player, or a player with no song that is not playing", () => {
    assert.strictEqual(M.isIdle(false, "Song", true), true);
    assert.strictEqual(M.isIdle(true, "", false), true);
    assert.strictEqual(M.isIdle(true, "  ", false), true);
    assert.strictEqual(M.isIdle(true, "", true), false); // a stream with no title still plays
    assert.strictEqual(M.isIdle(true, "Song", false), false); // paused is not idle
});

test("title scroll: only the overflow, never rushed", () => {
    assert.strictEqual(M.scrollDistance(300, 200), 100);
    assert.strictEqual(M.scrollDistance(150, 200), 0);
    assert.strictEqual(M.scrollDistance(200.2, 200), 1);
    assert.strictEqual(M.scrollMs(100), 2500);
    assert.strictEqual(M.scrollMs(5), 900);
});

test("times: elapsed, and the minus remaining", () => {
    assert.strictEqual(M.timeText(151.9), "2:31");
    assert.strictEqual(M.timeText(-3), "0:00");
    assert.strictEqual(M.timeText(3725), "62:05");
    assert.strictEqual(M.remainText(151, 234), "-1:23");
    assert.strictEqual(M.remainText(10, 0), "--:--");
    assert.strictEqual(M.remainText(300, 234), "-0:00");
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

test("layout B: about 520 x 186 on the island (owner, 2026-12-25), corners 32", () => {
    assert.deepStrictEqual(J(M.size(1, false, false, 0)), { width: 520, height: 186 });
    assert.strictEqual(M.RADIUS, 32);
});

test("idle: a taller card whatever else was open", () => {
    // the record on one lifted card: the content plus its inner margin, on the island
    const base = M.CARD_H + 2 * M.IN + 2 * M.PAD;
    assert.deepStrictEqual(J(M.size(1, false, false, 0, true)), { width: M.CARD_W + 2 * M.IN + 2 * M.PAD, height: base + M.IDLE_EXTRA });
    assert.strictEqual(M.size(1, true, true, 3, true).height, base + M.IDLE_EXTRA);
});

test("looks: 3D by default, clay and glass ready", () => {
    for (const n of ["depth", "clay", "glass"]) {
        const l = M.look(n);
        for (const k of ["key", "main", "record"]) assert.ok(l[k] && l[k].top && l[k].bottom, n + " " + k);
        assert.ok(l.shadowY >= 0 && l.halo > 0);
    }
    assert.strictEqual(M.look("nope"), M.LOOKS.depth);
    assert.strictEqual(M.look(undefined), M.LOOKS.depth);
});

test("switch between players: the next one, round and round; one player has no switch", () => {
    const a = { n: "a" }, b = { n: "b" }, c = { n: "c" };
    assert.strictEqual(M.nextPlayer([a, b, c], a), b);
    assert.strictEqual(M.nextPlayer([a, b, c], c), a);
    assert.strictEqual(M.nextPlayer([a, b], null), a);
    assert.strictEqual(M.nextPlayer([a], a), a);
    assert.strictEqual(M.nextPlayer([], null), null);
    assert.strictEqual(M.playerName("Mozilla Firefox"), "Firefox");
    assert.strictEqual(M.playerName("Spotify"), "Spotify");
    assert.strictEqual(M.playerName("VLC media player"), "VLC");
    assert.strictEqual(M.playerName(""), "Player");
    assert.strictEqual(M.playerName("A very long player name here"), "A very long p\u2026");
});
