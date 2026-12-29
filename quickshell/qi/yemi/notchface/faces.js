.pragma library
// YEMI-Shell: the bot's expressions by name, the scripts (what the bot does when something happens, the owner's own ones in
// Flags.islandFaceScripts) and when it shows. How an expression is drawn: ../notchbot/bot.js. Tests: tests/js/faces.test.js.
.import "../barpanel/motion.js" as M
var FACES = [
    ["calm", "Calm"], ["kiss", "Kiss"], ["cry", "Crying"], ["blank", "Blank"], ["cheeky", "Cheeky"], ["uneasy", "Uneasy"],
    ["sly", "Sly"], ["pout", "Pouting"], ["cool", "Unbothered"], ["curious", "Curious"], ["whistle", "Whistling"],
    ["sob", "Sobbing"], ["excited", "Excited"], ["angry", "Angry"], ["annoyed", "Annoyed"], ["ouch", "Ouch"], ["dizzy", "Dizzy"],
    ["smirk", "Smirk"], ["flirty", "Flirty"], ["bawl", "Bawling"], ["happy", "Happy"], ["doubt", "Doubtful"], ["evil", "Evil"],
    ["royal", "Royal"], ["love", "In love"], ["sleepy", "Sleepy"], ["confused", "Confused"], ["star", "Starstruck"]
];
function known(id) { return FACES.some(function (f) { return f[0] === id; }); }
// The expression called id. "left" and "right": looking to that side (the bar's panel there is open). Unknown: calm.
function face(id) {
    var f = FACES.filter(function (x) { return x[0] === id; })[0];
    return f ? { id: id, name: f[1] } : id === "left" || id === "right" ? { id: id, name: "Looking " + id } : face("calm");
}
// A drawing as its lines, | between them: the path, its colour (@ pink, else ink) and whether it is filled (# or @; ~ is for who draws it).
function lines(text) {
    return text.split("|").map(function (line) {
        var m = line.match(/^[#~@]*/)[0];
        return { d: line.slice(m.length), tone: m.indexOf("@") >= 0 ? "pink" : "ink", full: /[#@]/.test(m) };
    });
}

// The eyelids: a blink every 4.6 seconds.
function lid(t) { return M.keys(M.phase(t, 4.6), [[0, 1], [0.94, 1], [0.97, 0.08], [1, 1]]); }

// ── the scripts: what the face does when something happens ──
var EVENTS = [["nothing", "Nothing"], ["music", "Music plays"], ["notification", "A notification"], ["timer", "Timer ends"],
    ["low", "Battery is low"], ["call", "On a call"], ["dnd", "Do not disturb"], ["hot", "Running hot"]];
// How they start: steps of an expression and its seconds; loop: again and again.
var SCRIPTS = {
    nothing: { steps: [["calm", 4], ["curious", 2], ["flirty", 2], ["blank", 2], ["happy", 2]], loop: true },
    music: { steps: [["excited", 1]], loop: false },         // short: the cover waits for it (../notchtune)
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
