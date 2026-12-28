.pragma library
// YEMI-Shell: the island's face (owner, 2026-12-28; docs/BAR.md): two eyes and a mouth in white lines, no head. Here: the 28
// expressions as drawn, how their parts move, the scripts (what the face does when something happens, the owner's own ones in
// Flags.islandFaceScripts) and when the face shows. Tests: tests/js/faces.test.js.
.import "../barpanel/motion.js" as M

// ── the drawing: a page of 100 x 34 with 0,0 in its middle ──
// In a line: # filled, ~ mirrored on the right eye, ! blue, @ pink, ? red, | the next line.
var WIDE = 100, TALL = 34, STROKE = 2.5, EYE = { x: 21, y: -4 }, ASIDE = 4;
var EYES = {
    line: "M-9 0H9", ring: "M-9 0a9 9 0 1 0 18 0a9 9 0 1 0-18 0Z", small: "M-4.5 1a4.5 4.5 0 1 0 9 0a4.5 4.5 0 1 0-9 0Z",
    dot: "#M-7.5 0a7.5 7.5 0 1 0 15 0a7.5 7.5 0 1 0-15 0Z", bead: "#M-5 0a5 5 0 1 0 10 0a5 5 0 1 0-10 0Z", dome: "#M-8 3a8 8 0 0 1 16 0Z",
    open: "~M-2 -8.7A9 9 0 1 0 8.5 2.8", evil: "~#M-5 -8L8 5A9.5 9.5 0 0 1 -5 -8Z", half: "M-9 -4H9A9 9 0 0 1 -9 -4Z",
    lid: "M-9 -4H9A9 9 0 0 1 -9 -4Z|#M-3 -3H3V.5a3 3 0 0 1-6 0Z", brow: "~M-9 -9Q-6 -3 4 -3|#M-8 3a4 4 0 1 0 8 0a4 4 0 1 0-8 0Z",
    squint: "~M-7 -6L6 0L-7 6M-7 0H5",
    swirl: "M1.0 0.0L1.1 0.4L1.1 0.9L0.9 1.3L0.4 1.7L-0.2 2.0L-0.9 2.0L-1.6 1.8L-2.3 1.3L-2.8 0.5L-3.0 -0.5L-2.8 -1.5L-2.3 -2.5L-1.5 -3.3L-0.4 -3.8L0.9 -3.9L2.3 -3.5L3.4 -2.7L4.3 -1.5L4.8 -0.1L4.8 1.6L4.1 3.1L3.0 4.5L1.5 5.4L-0.4 5.8L-2.3 5.5L-4.1 4.6L-5.6 3.2L-6.5 1.2L-6.7 -1.0L-6.2 -3.2L-5.0 -5.2L-3.1 -6.7L-0.8 -7.6L1.7 -7.6L4.2 -6.8L6.3 -5.2L7.9 -2.9L8.6 -0.2L8.4 2.6L7.3 5.3",
    scribble: "M-7 -5H7L-6 -1.7H6L-7 1.7H7L-6 5H6", glance: "M-9 -3Q-1 -11 6 -3.5|#M-2 0a4 4 0 1 0 8 0a4 4 0 1 0-8 0Z",
    stream: "M-10 -5H10|!M-4 -4V8M4 -4V8", wicked: "~M-9 -9L10 6Q-8 7-9 -9Z", heart: "@M0 8C-13 -1 -7 -9 0 -3.5C7 -9 13 -1 0 8Z",
    shut: "M-8 -1Q0 7 8 -1", star: "#M0 -10Q1 -1 8 0Q1 1 0 10Q-1 1 -8 0Q-1 -1 0 -10Z",
    doubt: "M-9 -2H9A9 9 0 0 1 -9 -2Z|#M-3 -1H3V2a3 3 0 0 1-6 0Z|M-5 -8H5"
};
var MOUTHS = {
    cat: "M-8 2Q-7.5 6-4 6Q0 6 0 2Q0 6 4 6Q7.5 6 8 2", three: "M-4 -3Q1 -7 4 -2.5Q5.5 2.5 -1 3.5Q6.5 4 5 9Q1.5 14 -4 10", flat: "M-9 1H9",
    cry: "M-6 7Q-6 -1 0 -1Q6 -1 6 7Z", wail: "M-6.5 12Q-5 -2 0 -2Q5 -2 6.5 12Z",
    tongue: "M-9 1H9M-5 1V8a5 5 0 0 0 10 0V1M0 1.5V7M-12 -2Q-8 1-12 4M12 -2Q8 1 12 4",
    blob: "M0 -1C10 -1 12 8 5.5 10Q2 11 0 8.5Q-2 11-5.5 10C-12 8-10 -1 0 -1Z",
    lick: "M-8 2Q-7.5 6-4 6Q0 6 0 2Q0 6 4 6Q7.5 6 8 2M-4 6V7.5a4 4 0 0 0 8 0V6",
    yay: "M-8 2Q-7.5 6-4 6Q0 6 0 2Q0 6 4 6Q7.5 6 8 2M-5 6V9.5a3.5 3.5 0 0 0 3.5 3.5H1.5A3.5 3.5 0 0 0 5 9.5V6", frown: "M-7 9Q-6 2 0 2Q6 2 7 9",
    pill: "M-5 3H5a4 4 0 0 1 0 8H-5a4 4 0 0 1 0-8Z", pucker: "M-7 1Q-2 5.5-7 10M7 1Q2 5.5 7 10M-4.5 5.5H4.5",
    zig: "M-10 8L-6.5 3L-4 9L-1.5 4L1 9L3.5 4L6 8L10 5", smirk: "M-8 10Q3 12 5 3M3 5Q6 8 9 7", smile: "M-7 3Q-6 11 0 11Q6 11 7 3",
    drool: "M-7 0H7a4.8 4.8 0 0 1 0 9.5H5V12a3 3 0 0 1-6 0V9.5H-7a4.8 4.8 0 0 1 0-9.5Z", grin: "M-8 3Q0 7 8 3Q7 13 0 13Q-7 13-8 3Z",
    slash: "M-6 10L6 6", tri: "M0 0L4.5 11H-4.5Z", crown: "M-9 11V0L-4.5 5.5L0 -1.5L4.5 5.5L9 0V11Z", o: "M-3 6a3 3 0 1 0 6 0a3 3 0 1 0-6 0Z",
    little: "M-4 5Q0 8 4 5"
};
var EXTRAS = {
    tears: [{ x: -24, y: 7.5, d: "!M0 -5Q5 2 5 5A5 5 0 0 1-5 5Q-5 2 0 -5Z", move: "drip" }, { x: 24, y: 7.5, d: "!M0 -5Q5 2 5 5A5 5 0 0 1-5 5Q-5 2 0 -5Z", move: "drip2" }],
    mark: [{ x: 38, y: -11, d: "?M-5 -2Q-1.5 -1.5-2 -5M2 -5Q1.5 -1.5 5 -2M5 2Q1.5 1.5 2 5M-2 5Q-1.5 1.5-5 2", move: "beat" }],
    zz: [{ x: 35, y: -9, d: "M-2.5 -3H2.5L-2.5 3H2.5", move: "rise" }, { x: 42, y: -12, d: "M-2 -2H2L-2 2H2", move: "rise2" }],
    ask: [{ x: 37, y: -8, d: "M-3 -3Q-3 -7 0 -7Q3.5 -7 3.5 -4Q3.5 -1.5 0 0V1.5M0 5.5V5.6", move: "nod" }]
};
// id, name, eyes, mouth, how the eyes move, how the mouth moves, what else there is
var FACES = [
    ["calm", "Calm", "line", "cat", "", "nod", ""], ["kiss", "Kiss", "line", "three", "", "puff", ""],
    ["cry", "Crying", "line", "cry", "", "quiver", "tears"], ["blank", "Blank", "dot", "flat", "look", "", ""],
    ["cheeky", "Cheeky", "dome", "tongue", "", "nod", ""], ["uneasy", "Uneasy", "open", "blob", "", "quiver", ""],
    ["sly", "Sly", "evil", "cat", "look", "nod", ""], ["pout", "Pouting", "evil", "three", "", "puff", ""],
    ["cool", "Unbothered", "half", "lick", "look", "nod", ""], ["curious", "Curious", "ring", "cat", "look", "nod", ""],
    ["whistle", "Whistling", "ring", "three", "nod", "puff", ""], ["sob", "Sobbing", "ring", "wail", "quiver", "quiver", "tears"],
    ["excited", "Excited", "small", "yay", "hop", "puff", ""], ["angry", "Angry", "brow", "frown", "quiver", "", ""],
    ["annoyed", "Annoyed", "lid", "pill", "", "quiver", "mark"], ["ouch", "Ouch", "squint", "pucker", "quiver", "", ""],
    ["dizzy", "Dizzy", "swirl", "zig", "spin", "quiver", ""], ["smirk", "Smirk", "scribble", "smirk", "quiver", "nod", ""],
    ["flirty", "Flirty", "glance", "smile", "look", "nod", ""], ["bawl", "Bawling", "stream", "drool", "", "quiver", ""],
    ["happy", "Happy", "bead", "grin", "hop", "puff", ""], ["doubt", "Doubtful", "doubt", "slash", "look", "nod", ""],
    ["evil", "Evil", "wicked", "tri", "", "quiver", ""], ["royal", "Royal", "bead", "crown", "hop", "nod", ""],
    ["love", "In love", "heart", "smile", "beat", "nod", ""], ["sleepy", "Sleepy", "shut", "o", "breathe", "puff", "zz"],
    ["confused", "Confused", "line", "zig", "", "", "ask"], ["star", "Starstruck", "star", "grin", "beat", "puff", ""]
];

// The middle of a drawing, when it is not 0,0: a part turns and stretches around its own middle.
var EYES_MIDDLE = {
    small: [0, 1], dome: [0, -1], open: [-0.3, 0.2], evil: [0.8, -0.8], half: [0, 0.5], lid: [0, 0.5], brow: [-2.5, -1], squint: [-0.5, 0], swirl:
    [0.9, -0.9], glance: [-1.5, -1.6], stream: [0, 1.5], wicked: [0.5, -1.5], heart: [0, 1.3], shut: [0, 1], doubt: [0, -0.5]
};
var MOUTHS_MIDDLE = {
    cat: [0, 4], three: [0.6, 3.4], flat: [0, 1], cry: [0, 3], wail: [0, 5], tongue: [0, 5.5], blob: [0, 4.6], lick: [0, 6.8], yay: [0, 7.5], frown:
    [0, 5.5], pill: [0, 7], pucker: [0, 5.5], zig: [0, 6], smirk: [0.5, 6.7], smile: [0, 7], drool: [0, 7.5], grin: [0, 8], slash: [0, 8], tri: [0,
    5.5], crown: [0, 4.8], o: [0, 6], little: [0, 5.8]
};
var EXTRAS_MIDDLE = {
    tears: [0, 2.5], ask: [0.2, -0.7]
};

function known(id) { return FACES.some(function (f) { return f[0] === id; }); }
// The expression called id. "left" and "right": calm, looking to that side (the bar's panel there is open). Unknown: calm.
function face(id) {
    var f = FACES.filter(function (x) { return x[0] === id; })[0];
    if (f) return { id: id, name: f[1], eyes: f[2], mouth: f[3], eyeMove: f[4], mouthMove: f[5], extra: f[6], aside: 0 };
    if (id === "left" || id === "right") return { id: id, name: "Looking " + id, eyes: "dot", mouth: "cat", eyeMove: "", mouthMove: "nod", extra: "", aside: id === "left" ? -ASIDE : ASIDE };
    return face("calm");
}
// A drawing as its lines: the path, its colour (ink, blue, pink, red) and whether it is filled.
function lines(text) {
    return text.split("|").map(function (line) {
        var m = line.match(/^[#~!@?]*/)[0], d = line.slice(m.length), has = function (c) { return m.indexOf(c) >= 0; };
        return { d: d, tone: has("!") ? "blue" : has("@") ? "pink" : has("?") ? "red" : "ink", full: has("#") || has("@") || has("!") && d[d.length - 1] === "Z" };
    });
}
// Eyes that are a line, a picture or shut do not blink.
var NO_BLINK = ["line", "squint", "swirl", "scribble", "stream", "shut", "heart", "star"];
// The parts of an expression: left eye, right eye, mouth, and what else there is.
function parts(id) {
    var f = face(id), e = lines(EYES[f.eyes]), m = EYES_MIDDLE[f.eyes] || [0, 0], blinks = NO_BLINK.indexOf(f.eyes) < 0, mm = MOUTHS_MIDDLE[f.mouth] || [0, 0];
    var eye = function (side) {
        return { kind: "eye", x: f.aside + side * EYE.x, y: EYE.y, flip: side > 0 && EYES[f.eyes][0] === "~", lines: e, cx: m[0], cy: m[1], move: f.eyeMove, blinks: blinks };
    };
    var more = (EXTRAS[f.extra] || []).map(function (x) {
        var c = EXTRAS_MIDDLE[f.extra] || [0, 0];
        return { kind: "extra", x: x.x, y: x.y, flip: false, lines: lines(x.d), cx: c[0], cy: c[1], move: x.move, blinks: false };
    });
    return [eye(-1), eye(1), { kind: "mouth", x: f.aside, y: 0, flip: false, lines: lines(MOUTHS[f.mouth]), cx: mm[0], cy: mm[1], move: f.mouthMove, blinks: false }].concat(more);
}

// ── how it moves ──
// What a movement does at `t` seconds. x, y: units of the drawing; w, h: 1 as drawn; turn: degrees; show: 0..1.
function move(kind, t) {
    var v = { x: 0, y: 0, w: 1, h: 1, turn: 0, show: 1 }, p;
    if (kind === "nod") v.y = -0.5 + 1.4 * M.swing(t, 2.4);
    else if (kind === "breathe") v.y = -0.4 + 1.6 * M.swing(t, 3.6);
    else if (kind === "hop") v.y = 1 - 2.6 * M.swing(t, 0.7);
    else if (kind === "puff") { p = M.swing(t, 1.5); v.w = 1 - 0.16 * p; v.h = 1 - 0.1 * p; }
    else if (kind === "quiver") { p = M.phase(t, 0.2); v.x = p < 0.5 ? 2 * p - 0.5 : 1.5 - 2 * p; }
    else if (kind === "look") v.x = M.keys(M.phase(t, 5), [[0, 0], [0.3, 0], [0.38, -2.6], [0.58, -2.6], [0.66, 2.6], [0.88, 2.6], [1, 0]]);
    else if (kind === "spin") v.turn = -360 * M.phase(t, 1.8);
    else if (kind === "beat") v.w = v.h = M.keys(M.phase(t, 1.1), [[0, 1], [0.2, 1.2], [0.4, 1], [1, 1]]);
    else if (kind === "drip" || kind === "drip2") {                    // a tear: it grows, slides down and fades
        p = M.phase(t, 1.6, kind === "drip2" ? 0.5 : 0);
        v.y = M.keys(p, [[0, -4], [0.25, -1], [0.65, 1], [1, 4]]);
        v.w = v.h = M.keys(p, [[0, 0.3], [0.25, 1], [0.65, 1], [1, 0.7]]);
        v.show = M.keys(p, [[0, 0], [0.25, 1], [0.65, 1], [1, 0]]);
    } else if (kind === "rise" || kind === "rise2") {                  // a "z" floating up
        p = M.phase(t, 2.8, kind === "rise2" ? 0.43 : 0);
        v.x = -2 + 5 * M.out(p); v.y = 5 - 10 * M.out(p);
        v.show = M.keys(p, [[0, 0], [0.35, 1], [0.6, 1], [1, 0]]);
    }
    return v;
}
// The eyelids: a blink every 4.6 seconds.
function lid(t) { return M.keys(M.phase(t, 4.6), [[0, 1], [0.94, 1], [0.97, 0.08], [1, 1]]); }
// How a part stands. t: seconds, below 0 for a still picture. open: 1, and down to 0 while one expression makes way for the next.
function pose(part, t, open) {
    var v = move(t < 0 ? "" : part.move, t);
    if (part.kind === "eye") v.h *= (part.blinks && t >= 0 ? lid(t) : 1) * (0.06 + 0.94 * open);
    else if (part.kind === "mouth") { v.w *= 0.5 + 0.5 * open; v.h *= 0.3 + 0.7 * open; }
    else { v.w *= open; v.h *= open; }
    return v;
}
// Milliseconds until something has moved enough to be seen (a sixth of a pixel), so a calm face is drawn a few times a second
// and not sixty. px: pixels in one unit of the drawing.
function wait(list, t, px) {
    var now = list.map(function (p) { return pose(p, t, 1); });
    for (var ms = 16; ms < 1000; ms += 16)
        for (var i = 0; i < list.length; i++) {
            var a = now[i], b = pose(list[i], t + ms / 1000, 1);
            var by = Math.max(Math.abs(a.x - b.x), Math.abs(a.y - b.y), 8 * Math.abs(a.w - b.w), 8 * Math.abs(a.h - b.h), 0.14 * Math.abs(a.turn - b.turn), 3 * Math.abs(a.show - b.show));
            if (by * px >= 0.16) return ms;
        }
    return 1000;
}

// ── the scripts: what the face does when something happens ──
var EVENTS = [["nothing", "Nothing"], ["music", "Music plays"], ["notification", "A notification"], ["timer", "Timer ends"],
    ["low", "Battery is low"], ["call", "On a call"], ["dnd", "Do not disturb"], ["hot", "Running hot"]];
// How they start: steps of an expression and its seconds; loop: again and again.
var SCRIPTS = {
    nothing: { steps: [["calm", 4], ["curious", 2], ["flirty", 2], ["blank", 2], ["happy", 2]], loop: true },
    music: { steps: [["excited", 1], ["whistle", 5]], loop: true },
    notification: { steps: [["star", 1], ["curious", 2]], loop: false },
    timer: { steps: [["excited", 2], ["cheeky", 2]], loop: false },
    low: { steps: [["uneasy", 2], ["cry", 3]], loop: false },
    call: { steps: [["happy", 4], ["calm", 2]], loop: true },
    dnd: { steps: [["sleepy", 5]], loop: true },
    hot: { steps: [["dizzy", 3], ["annoyed", 2]], loop: false }
};
var MOST = 10, LONGEST = 20;               // steps in a script, seconds in a step
function seconds(n) { n = Math.round(+n); return n >= 1 ? Math.min(LONGEST, n) : 1; }
function same(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
// A script from the settings file, made safe; without a single step that can be used, the one it starts with.
function tidy(script, start) {
    var steps = script && script.steps && script.steps.length ? script.steps : [], good = [];
    for (var i = 0; i < steps.length && good.length < MOST; i++) if (steps[i] && known(steps[i][0])) good.push([steps[i][0], seconds(steps[i][1])]);
    return good.length ? { steps: good, loop: script.loop === true } : { steps: start.steps, loop: start.loop };
}
// All eight, from what is saved ({ event: script }, only the ones that were changed).
function scripts(saved) {
    var all = {};
    EVENTS.forEach(function (e) { all[e[0]] = tidy(saved && saved[e[0]], SCRIPTS[e[0]]); });
    return all;
}
// What to save after `event` got this script. One that is as it started is not kept.
function save(saved, event, script) {
    var out = {};
    EVENTS.forEach(function (e) { var s = e[0] === event ? script : saved && saved[e[0]]; if (s && !same(tidy(s, SCRIPTS[e[0]]), SCRIPTS[e[0]])) out[e[0]] = s; });
    return out;
}
function edit(script, i, step) { return { steps: script.steps.map(function (s, k) { return k === i ? step : s; }), loop: script.loop }; }
function setFace(script, i, id) { return edit(script, i, [id, script.steps[i][1]]); }
function longer(script, i, by) { return edit(script, i, [script.steps[i][0], seconds(script.steps[i][1] + by)]); }
function add(script) { return script.steps.length >= MOST ? script : { steps: script.steps.concat([["happy", 2]]), loop: script.loop }; }
function remove(script, i) { return script.steps.length < 2 ? script : { steps: script.steps.filter(function (s, k) { return k !== i; }), loop: script.loop }; }
function repeat(script, on) { return { steps: script.steps, loop: on }; }
function total(script) { return script.steps.reduce(function (n, s) { return n + s[1]; }, 0); }
// Where a script is `secs` seconds after its start: which step, how long that one still lasts, and whether it is over.
function at(script, secs) {
    var len = total(script), p = script.loop ? secs % len : secs, last = script.steps.length - 1;
    for (var i = 0; i <= last; i++) { if (p < script.steps[i][1]) return { i: i, left: script.steps[i][1] - p, over: false }; p -= script.steps[i][1]; }
    return { i: last, left: 0, over: true };
}

// ── when it shows (the owner: "the face reacts, then makes way") ──
// With nothing on the island, the face is what it shows. When something starts, the face plays the script for it once and then
// makes way for what the island shows for it; if the island shows nothing for it, a script that repeats goes on for as long as
// it lasts. A notification or a timer that ended is one moment: the face reacts when the island is free again.
var LASTING = ["low", "hot", "call", "music", "dnd"];        // the most important first
var AGAIN = 8;                             // seconds something has to be gone before it counts as starting again (the next song is the same music)
var LATE = 20;                             // seconds a moment may wait for a free island
function fresh() { return { event: "", since: 0, gone: {}, done: {}, asked: "", askedAt: 0 }; }
function ask(s, event, now) { return Object.assign({}, s, { asked: event, askedAt: now }); }
// s: the state so far; now: seconds; own: what the island shows by itself: one of LASTING, "" for nothing, null for anything
// else; live: which of LASTING go on; all: the scripts; side: "left" or "right" while a panel of the bar is open there.
// Returns { state, shown, face, next }; next: seconds until this has to be asked again, 0 when only a change matters.
function react(s, now, own, live, all, side) {
    s = Object.assign({}, s, { gone: Object.assign({}, s.gone), done: Object.assign({}, s.done) });
    LASTING.forEach(function (e) {
        if (!live[e]) { if (!s.gone[e]) s.gone[e] = now; return; }
        if (s.gone[e] && now - s.gone[e] >= AGAIN) { s.done[e] = false; if (s.event === e) s.event = ""; }
        s.gone[e] = 0;
    });
    if (s.asked && now - s.askedAt > LATE) s.asked = "";
    if (own === null) return { state: s, shown: false, face: "calm", next: 0 };

    var once = function (e) { return !!all[e] && s.event === e && now - s.since < total(all[e]); };       // still in its first round
    var going = LASTING.filter(function (e) { return live[e]; }), next = "nothing";
    if (own !== "") next = once(own) || !s.done[own] ? own : "";
    else if (once(s.event) && s.event !== "nothing" && (live[s.event] || LASTING.indexOf(s.event) < 0)) next = s.event;
    else if (s.asked) { next = s.asked; s.asked = ""; s.event = ""; }
    else {
        var first = going.filter(function (e) { return !s.done[e]; })[0], stays = going.filter(function (e) { return all[e].loop; })[0];
        next = first || stays || "nothing";
    }
    if (next !== s.event) { s.event = next; s.since = now; }
    if (next !== "" && next !== "nothing") s.done[next] = true;
    if (next === "") return { state: s, shown: false, face: "calm", next: 0 };
    var step = at(all[next], now - s.since);
    return { state: s, shown: true, face: side && (next === "nothing" || own === "" && s.done[next] && !once(next)) ? side : all[next].steps[step.i][0], next: step.left };
}
