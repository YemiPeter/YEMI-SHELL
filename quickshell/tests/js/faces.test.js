// The island's face (qi/yemi/notchface/faces.js): the expressions, how they move, the scripts, and when it shows.
const { test } = require("node:test");
const assert = require("node:assert");
const path = require("node:path");
const { load } = require("./load.js");
const F = load("faces.js", path.resolve(__dirname, "../../qi/yemi/notchface"));
const plain = x => JSON.parse(JSON.stringify(x));

test("28 expressions, each with a name; one that is not known is calm", () => {
    assert.strictEqual(F.FACES.length, 28);
    assert.strictEqual(new Set(F.FACES.map(f => f[0])).size, 28);
    for (const [id, name] of F.FACES) { assert.ok(name && F.known(id), id); assert.deepStrictEqual(plain(F.face(id)), { id, name }); }
    assert.deepStrictEqual(plain(F.face("left")), { id: "left", name: "Looking left" });
    assert.strictEqual(F.face("no such face").id, "calm");
});

test("a drawing says its colour and what is filled", () => {
    const l = plain(F.lines("M0 0H4|#M1 1Z|@M2 2Z|~#M3 3H9"));
    assert.deepStrictEqual(l.map(x => x.tone + (x.full ? "+" : "")), ["ink", "ink+", "pink+", "ink+"]);
    assert.deepStrictEqual(l.map(x => x.d), ["M0 0H4", "M1 1Z", "M2 2Z", "M3 3H9"]);
});

test("the eyes blink every 4.6 seconds", () => {
    assert.strictEqual(F.lid(1), 1);
    assert.ok(Math.abs(F.lid(4.6 * 0.97) - 0.08) < 1e-6);
    assert.ok(Math.abs(F.lid(4.6 * 1.97) - 0.08) < 1e-6);
});

test("a script from the settings file is made safe", () => {
    const all = F.scripts({ music: { steps: [["star", 3], ["nobody", 2], null, ["cry", 99], ["kiss", "x"], ["calm", 0.2]], loop: true }, dnd: { steps: [] }, hot: 7, other: {} });
    assert.deepStrictEqual(plain(all.music), { steps: [["star", 3], ["cry", 20], ["kiss", 1], ["calm", 1]], loop: true });
    for (const e of ["dnd", "hot", "nothing", "call"]) assert.deepStrictEqual(plain(all[e]), plain(F.SCRIPTS[e]));
    assert.strictEqual(F.tidy({ steps: Array(30).fill(["calm", 1]) }, F.SCRIPTS.music).steps.length, 10);
    assert.strictEqual(Object.keys(all).join(), F.EVENTS.map(e => e[0]).join());
    for (const e of F.EVENTS) assert.deepStrictEqual(plain(F.tidy(F.SCRIPTS[e[0]], F.SCRIPTS.nothing)), plain(F.SCRIPTS[e[0]]));      // the ones it starts with are safe themselves
});

test("only a script that was changed is saved, and putting it back removes it", () => {
    const mine = F.setFace(F.SCRIPTS.music, 0, "love");
    const saved = plain(F.save({}, "music", mine));
    assert.deepStrictEqual(saved, { music: { steps: [["love", 1]], loop: false } });
    assert.deepStrictEqual(plain(F.save(saved, "hot", F.repeat(F.SCRIPTS.hot, true))), { music: saved.music, hot: { steps: [["dizzy", 3], ["annoyed", 2]], loop: true } });
    assert.deepStrictEqual(plain(F.save(saved, "music", F.SCRIPTS.music)), {});
    assert.deepStrictEqual(plain(F.save(null, "music", F.SCRIPTS.music)), {});
});

test("a script is changed step by step, within its limits, and never the one it came from", () => {
    const s = F.SCRIPTS.notification, was = JSON.stringify(s);
    assert.deepStrictEqual(plain(F.longer(s, 0, 1).steps), [["star", 2], ["curious", 2]]);
    assert.deepStrictEqual(plain(F.longer(s, 0, -1).steps), [["star", 1], ["curious", 2]]);
    assert.strictEqual(F.longer(s, 1, 50).steps[1][1], 20);
    assert.deepStrictEqual(plain(F.add(s).steps), [["star", 1], ["curious", 2], ["happy", 2]]);
    assert.deepStrictEqual(plain(F.remove(s, 0).steps), [["curious", 2]]);
    assert.strictEqual(F.remove(F.remove(s, 0), 0).steps.length, 1);
    let long = s; for (let i = 0; i < 20; i++) long = F.add(long);
    assert.strictEqual(long.steps.length, 10);
    assert.strictEqual(F.repeat(s, true).loop, true);
    assert.strictEqual(JSON.stringify(s), was);
});

test("where a script is after some seconds", () => {
    const s = F.SCRIPTS.notification;                                  // star 1, curious 2
    assert.deepStrictEqual(plain([F.at(s, 0), F.at(s, 1), F.at(s, 2.5)]), [{ i: 0, left: 1, over: false }, { i: 1, left: 2, over: false }, { i: 1, left: 0.5, over: false }]);
    assert.strictEqual(F.at(s, 3).over, true);
    assert.deepStrictEqual(plain(F.at(F.repeat(s, true), 4.5)), { i: 1, left: 1.5, over: false });
});

// A pretend island: tell it what goes on and what it shows, and let time pass.
function island(saved) {
    let s = F.fresh(), now = 100, own = "", live = {}, side = "", out;
    const all = F.scripts(saved || {}), turn = () => { out = F.react(s, now, own, live, all, side); s = out.state; return out.shown ? out.face : "-"; };
    return { set(o) { if ("own" in o) own = o.own; if (o.live) live = o.live; if ("side" in o) side = o.side; if (o.ask) s = F.ask(s, o.ask, now); return turn(); }, after(d) { now += d; return turn(); }, next: () => out.next, event: () => s.event };
}

test("with nothing on the island the face goes through its resting script, again and again", () => {
    const i = island();
    assert.strictEqual(i.set({}), "calm");
    assert.strictEqual(i.next(), 4);
    assert.deepStrictEqual([i.after(4), i.after(2), i.after(2), i.after(2), i.after(2), i.after(4)], ["curious", "flirty", "blank", "happy", "calm", "curious"]);
});

test("music starts: the face reacts for its script, then makes way for the cover; the next song is the same music", () => {
    const i = island(); i.set({});
    assert.strictEqual(i.set({ own: "music", live: { music: true } }), "excited");
    assert.strictEqual(i.after(0.9), "excited");
    assert.strictEqual(i.after(0.1), "-");
    assert.strictEqual(i.next(), 0);
    i.set({ own: "", live: {} }); i.after(2);                         // between two songs
    assert.strictEqual(i.set({ own: "music", live: { music: true } }), "-");
    i.set({ own: "", live: {} });
    assert.strictEqual(i.after(8), "blank");                          // resting meanwhile, 8 seconds in
    assert.strictEqual(i.set({ own: "music", live: { music: true } }), "excited");
});

test("something else on the island hides the face; its reaction goes on by the clock", () => {
    const i = island({ music: { steps: [["excited", 1], ["whistle", 5]], loop: true } }); i.set({});
    i.set({ own: "music", live: { music: true } });
    assert.strictEqual(i.set({ own: null }), "-");                    // the volume was changed
    i.after(2);
    assert.strictEqual(i.set({ own: "music" }), "whistle");
    i.set({ own: null }); i.after(5);
    assert.strictEqual(i.set({ own: "music" }), "-");
    assert.strictEqual(i.set({ own: null, live: {} }), "-");
    i.after(60);
    assert.strictEqual(i.set({ own: "music", live: { music: true } }), "excited");      // it stopped and started while the island was busy
});

test("a long script that is cut by a pause starts from its beginning", () => {
    const i = island({ music: { steps: [["love", 20], ["star", 20]], loop: false } }); i.set({});
    i.set({ own: "music", live: { music: true } }); i.after(5);
    i.set({ own: null, live: {} }); i.after(10);
    assert.strictEqual(i.set({ own: "music", live: { music: true } }), "love");
    assert.strictEqual(i.next(), 20);
});

test("a notification and a finished timer: once the island is free, and not long after", () => {
    const i = island(); i.set({});
    assert.strictEqual(i.set({ own: null, ask: "notification" }), "-");                 // its card is open
    i.after(6);
    assert.strictEqual(i.set({ own: "" }), "star");
    assert.deepStrictEqual([i.after(1), i.after(2)], ["curious", "calm"]);
    i.set({ own: null, ask: "timer" }); i.after(21);
    i.set({ own: "" });
    assert.strictEqual(i.event(), "nothing");                         // too late to react
    assert.strictEqual(i.set({ ask: "timer" }), "excited");
});

test("what the island shows nothing for: once, or for as long as it lasts when the script repeats", () => {
    const i = island(); i.set({});
    assert.strictEqual(i.set({ live: { low: true } }), "uneasy");     // Battery is low does not repeat
    assert.deepStrictEqual([i.after(2), i.after(3)], ["cry", "calm"]);
    assert.strictEqual(i.set({ live: { low: true, dnd: true } }), "sleepy");
    assert.deepStrictEqual([i.after(5), i.after(100)], ["sleepy", "sleepy"]);           // Do not disturb does
    assert.strictEqual(i.set({ live: { low: true } }), "calm");
    i.set({ live: {} }); i.after(10);
    assert.strictEqual(i.set({ live: { dnd: true } }), "sleepy");
    i.after(1);
    assert.strictEqual(i.set({ live: {} }), "calm");                  // switched off again: it stops at once
});

test("two at once: the more important one first, then the other", () => {
    const i = island(); i.set({});
    assert.strictEqual(i.set({ live: { dnd: true, hot: true } }), "dizzy");
    assert.deepStrictEqual([i.after(3), i.after(2)], ["annoyed", "sleepy"]);
});

test("a panel of the bar is open: the resting face looks that way, a reaction is not cut", () => {
    const i = island(); i.set({});
    assert.strictEqual(i.set({ side: "right" }), "right");
    assert.strictEqual(i.set({ ask: "notification" }), "star");
    i.after(3);
    assert.strictEqual(i.after(0), "right");
    assert.strictEqual(i.set({ side: "" }), "calm");
    i.set({ live: { dnd: true } }); i.after(6);
    assert.strictEqual(i.set({ side: "right" }), "right");            // a repeating script lets it look too
});
