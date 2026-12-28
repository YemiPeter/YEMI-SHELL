// The resting island: the time and the battery (qi/yemi/notchrest/notchrest.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchrest/notchrest.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.R={LOOKS,normLook,parts,dayLabel,digits,batteryTint,fill,LOW};", C);
const R = C.R;
const J = v => JSON.parse(JSON.stringify(v));

test("four clocks, two-tone by default, off allowed", () => {
    assert.deepStrictEqual(J(R.LOOKS), ["twotone", "day", "tiles", "light"]);
    assert.strictEqual(R.normLook(undefined), "twotone");
    assert.strictEqual(R.normLook("tiles"), "tiles");
    assert.strictEqual(R.normLook("off"), "off");
    assert.strictEqual(R.normLook("nope"), "twotone");
});

test("the time's parts, 24 and 12 hour; the day; the tiles' digits", () => {
    const d = new Date(2026, 11, 26, 14, 5);
    assert.deepStrictEqual(J(R.parts(d)), { h: "14", m: "05", h12: "2", ampm: "PM" });
    assert.deepStrictEqual(J(R.parts(new Date(2026, 11, 26, 0, 30))), { h: "00", m: "30", h12: "12", ampm: "AM" });
    assert.strictEqual(R.parts(new Date(2026, 11, 26, 12, 0)).ampm, "PM");
    assert.strictEqual(R.dayLabel(d), "Sat 26");
    assert.deepStrictEqual(J(R.digits(d)), ["1", "4", "0", "5"]);
});

test("the battery: green while charging, red at 15 % or less, a clamped fill", () => {
    assert.strictEqual(R.batteryTint(78, false), "#e8e8ec");
    assert.strictEqual(R.batteryTint(15, false), "#ff6b6b");
    assert.strictEqual(R.batteryTint(16, false), "#e8e8ec");
    assert.strictEqual(R.batteryTint(10, true), "#69db7c");
    assert.strictEqual(R.fill(78), 0.78);
    assert.strictEqual(R.fill(140), 1);
    assert.strictEqual(R.fill(-3), 0);
});

test("music faces: clock by default, off allowed; discs spin, the square cover does not; titles", () => {
    const M = {}; vm.runInNewContext(src + "\nthis.R={MUSIC,normMusic,spins,title};", M);
    const X = M.R;
    assert.deepStrictEqual(J(X.MUSIC), ["clock", "song", "record", "glow", "small"]);
    assert.strictEqual(X.normMusic(undefined), "clock");
    assert.strictEqual(X.normMusic("record"), "record");
    assert.strictEqual(X.normMusic("off"), "off");
    assert.ok(X.spins("clock") && X.spins("record") && X.spins("glow") && X.spins("small"));
    assert.ok(!X.spins("song"));
    assert.strictEqual(X.title("  Blinding   Lights "), "Blinding Lights");
    assert.strictEqual(X.title(""), "Playing");
    assert.strictEqual(X.title("A very very long song title here", 12), "A very very…");
});

test("smart battery: pops up on a plug change and past each tens mark down, stays when low; the number inside", () => {
    const B = {}; vm.runInNewContext(src + "\nthis.R={peekFor,stays,inside,PEEK_MS,PEEK_EVERY_MS};", B);
    const X = B.R;
    assert.strictEqual(X.peekFor(-1, 80, false, false), false);
    assert.strictEqual(X.peekFor(80, 80, false, true), true);    // plugged in
    assert.strictEqual(X.peekFor(80, 80, true, false), true);    // unplugged
    assert.strictEqual(X.peekFor(71, 70, false, false), false);  // still the 70s
    assert.strictEqual(X.peekFor(70, 69, false, false), true);   // into the 60s
    assert.strictEqual(X.peekFor(60, 61, true, true), false);    // charging up: no pop
    assert.ok(X.stays(20, false) && !X.stays(21, false) && !X.stays(10, true));
    assert.strictEqual(X.inside(78.4), "78");
    assert.strictEqual(X.inside(130), "100");
    assert.ok(X.PEEK_MS >= 3000 && X.PEEK_EVERY_MS >= 5 * 60 * 1000);
});

test("timers: ring by default, the countdown, the tiles, the last ten seconds, the name", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={TIMERS,normTimer,urgent,countdown,tileDigits,timerName};", T);
    const X = T.R;
    assert.deepStrictEqual(J(X.TIMERS), ["ring", "chip", "liquid", "tiles"]);
    assert.strictEqual(X.normTimer(undefined), "ring");
    assert.strictEqual(X.normTimer("liquid"), "liquid");
    assert.strictEqual(X.normTimer("off"), "off");
    assert.strictEqual(X.countdown(272), "4:32");
    assert.strictEqual(X.countdown(62), "1:02");
    assert.strictEqual(X.countdown(3725), "1:02:05");
    assert.strictEqual(X.countdown(-4), "0:00");
    assert.deepStrictEqual(J(X.tileDigits(272)), ["0", "4", "3", "2"]);
    assert.deepStrictEqual(J(X.tileDigits(3725)), ["0", "1", "0", "2"]);
    assert.ok(X.urgent(7, true) && X.urgent(10, true));
    assert.ok(!X.urgent(11, true) && !X.urgent(7, false) && !X.urgent(0, true));
    assert.strictEqual(X.timerName("Tea"), "Tea");
    assert.strictEqual(X.timerName("Quickintosh timer"), "Timer");
    assert.strictEqual(X.timerName(""), "Timer");
});

test("stopwatch: ring by default, the ring fills once a minute", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={STOPWATCHES,normStopwatch,minuteFill};", T);
    const X = T.R;
    assert.deepStrictEqual(J(X.STOPWATCHES), ["ring", "chip", "tiles"]);
    assert.strictEqual(X.normStopwatch(undefined), "ring");
    assert.strictEqual(X.normStopwatch("liquid"), "ring");
    assert.strictEqual(X.normStopwatch("tiles"), "tiles");
    assert.strictEqual(X.normStopwatch("off"), "off");
    assert.strictEqual(X.minuteFill(0), 0);
    assert.strictEqual(X.minuteFill(30), 0.5);
    assert.strictEqual(X.minuteFill(745), 25 / 60);
    assert.strictEqual(X.minuteFill(-3), 0);
});

test("pomodoro: ring by default, the phase word, the rounds, how much is left", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={POMODOROS,normPomodoro,phaseWord,isBreak,roundsDone,phaseLeft};", T);
    const X = T.R;
    assert.deepStrictEqual(J(X.POMODOROS), ["ring", "chip", "bar"]);
    assert.strictEqual(X.normPomodoro(undefined), "ring");
    assert.strictEqual(X.normPomodoro("tiles"), "ring");
    assert.strictEqual(X.normPomodoro("bar"), "bar");
    assert.strictEqual(X.normPomodoro("off"), "off");
    assert.strictEqual(X.phaseWord("focus"), "Focus");
    assert.strictEqual(X.phaseWord("break"), "Break");
    assert.strictEqual(X.phaseWord("longBreak"), "Long break");
    assert.ok(X.isBreak("break") && X.isBreak("longBreak") && !X.isBreak("focus"));
    assert.strictEqual(X.roundsDone(2, 4), 2);
    assert.strictEqual(X.roundsDone(5, 4), 1);
    assert.strictEqual(X.roundsDone(3, 0), 0);
    assert.strictEqual(X.phaseLeft(750, 1500), 0.5);
    assert.strictEqual(X.phaseLeft(2000, 1500), 1);
    assert.strictEqual(X.phaseLeft(10, 0), 0);
});

test("meeting: ring by default, when, the big minutes, the app from the link", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={MEETINGS,normMeeting,minsTo,meetWhen,bigParts,meetApp};", T);
    const X = T.R;
    assert.deepStrictEqual(J(X.MEETINGS), ["ring", "join", "app", "big"]);
    assert.strictEqual(X.normMeeting(undefined), "ring");
    assert.strictEqual(X.normMeeting("chip"), "ring");
    assert.strictEqual(X.normMeeting("big"), "big");
    assert.strictEqual(X.normMeeting("off"), "off");
    assert.strictEqual(X.minsTo(240000, 0), 4);
    assert.strictEqual(X.minsTo(0, 420000), -7);
    assert.strictEqual(X.meetWhen(4), "in 4 min");
    assert.strictEqual(X.meetWhen(0), "now");
    assert.strictEqual(X.meetWhen(-7), "started 7 min ago");
    assert.deepStrictEqual(J(X.bigParts(4)), ["4", "min"]);
    assert.deepStrictEqual(J(X.bigParts(0)), ["Now", "starting"]);
    assert.deepStrictEqual(J(X.bigParts(-3)), ["3", "min in"]);
    assert.strictEqual(X.meetApp("https://meet.google.com/abc-defg-hij").name, "Meet");
    assert.strictEqual(X.meetApp("https://us02web.zoom.us/j/123").name, "Zoom");
    assert.strictEqual(X.meetApp("https://teams.microsoft.com/l/meetup-join/x").name, "Teams");
    assert.strictEqual(X.meetApp("https://example.org/call").name, "Meeting");
});

test("charging: bolt by default, full, the time to full", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={CHARGES,normCharge,isFull,toFull};", T);
    const X = T.R;
    assert.deepStrictEqual(J(X.CHARGES), ["bolt", "battery", "ring", "liquid", "time"]);
    assert.strictEqual(X.normCharge(undefined), "bolt");
    assert.strictEqual(X.normCharge("chip"), "bolt");
    assert.strictEqual(X.normCharge("liquid"), "liquid");
    assert.strictEqual(X.normCharge("off"), "off");
    assert.ok(X.isFull(100, false) && X.isFull(97, true) && !X.isFull(74, false));
    assert.strictEqual(X.toFull(2280), "full in 38 min");
    assert.strictEqual(X.toFull(3900), "full in 1 h 05");
    assert.strictEqual(X.toFull(20), "full in 1 min");
    assert.strictEqual(X.toFull(0), "");
});

test("low battery: 20 % on battery, red at 10 %, the time left", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={LOW_PCT,CRIT_PCT,isLow,lowTint,toEmpty};", T);
    const X = T.R;
    assert.ok(X.isLow(20, true) && X.isLow(6, true));
    assert.ok(!X.isLow(21, true) && !X.isLow(10, false));
    assert.strictEqual(X.lowTint(18), "#ffa94d");
    assert.strictEqual(X.lowTint(10), "#ff6b6b");
    assert.strictEqual(X.toEmpty(2880), "48 min left");
    assert.strictEqual(X.toEmpty(4800), "1 h 20 left");
    assert.strictEqual(X.toEmpty(0), "");
});

test("running hot: three hot readings, cools below 78, red at 95, gauge and fan words", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={HOTS,normHot,heatStep,heatTint,heatWord,degrees,heatFill,fanText,fanTurn};", T);
    const X = T.R;
    assert.strictEqual(X.normHot("nope"), "chip");
    assert.deepStrictEqual([...X.HOTS], ["chip", "gauge", "embers", "fan"]);
    let s = null; const run = (...ts) => ts.map(t => (s = X.heatStep(s, t)).hot);
    assert.deepStrictEqual(run(90, 90, 60, 86, 86, 85), [false, false, false, false, false, true]);
    assert.deepStrictEqual(run(80, 78, 77, 86), [true, true, false, false]);
    assert.strictEqual(X.heatTint(94), "#ffa94d"); assert.strictEqual(X.heatTint(95), "#ff6b6b");
    assert.strictEqual(X.heatWord(86), "running hot"); assert.strictEqual(X.heatWord(97), "too hot");
    assert.strictEqual(X.degrees(85.6), "86°");
    assert.strictEqual(X.heatFill(75), 0.5); assert.strictEqual(X.heatFill(120), 1); assert.strictEqual(X.heatFill(20), 0);
    assert.strictEqual(X.fanText(3015, true), "fan 3000"); assert.strictEqual(X.fanText(0, true), "fan off"); assert.strictEqual(X.fanText(3000, false), "");
    assert.strictEqual(X.fanTurn(0, 5800), 0); assert.ok(X.fanTurn(5000, 5800) > X.fanTurn(2000, 5800));
});

test("recording: the looks, the time, the camcorder's counter", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={RECORDS,normRecord,recTime,tape};", T);
    const X = T.R;
    assert.deepStrictEqual([...X.RECORDS], ["stop", "dot", "chip", "camcorder"]);
    assert.strictEqual(X.normRecord("x"), "stop");
    assert.strictEqual(X.recTime(134), "2:14"); assert.strictEqual(X.recTime(3734), "1:02:14"); assert.strictEqual(X.recTime(-3), "0:00");
    assert.strictEqual(X.tape(134), "00:02:14"); assert.strictEqual(X.tape(3734), "01:02:14");
});

test("camera or mic: the looks, app names, who is named first, muted bars", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={MICCAMS,normMicCam,appName,micCamInfo,micCamWho,micBar};", T);
    const X = T.R, J = v => JSON.parse(JSON.stringify(v));
    assert.deepStrictEqual([...X.MICCAMS], ["who", "badges", "capsule", "mute"]);
    assert.strictEqual(X.normMicCam("x"), "who");
    assert.strictEqual(X.appName("firefox-bin\n"), "Firefox"); assert.strictEqual(X.appName("chrome"), "Chrome"); assert.strictEqual(X.appName(""), "");
    assert.deepStrictEqual(J(X.micCamInfo([], "")), { cam: false, mic: false, app: "", more: 0 });
    assert.deepStrictEqual(J(X.micCamInfo([{ kind: "mic", app: "Discord" }, { kind: "screen", app: "OBS" }], "")), { cam: false, mic: true, app: "Discord", more: 0 });
    assert.deepStrictEqual(J(X.micCamInfo([{ kind: "mic", app: "Discord" }], "Chrome")), { cam: true, mic: true, app: "Chrome", more: 1 });
    assert.deepStrictEqual(J(X.micCamInfo([{ kind: "mic", app: "Zoom" }, { kind: "camera", app: "Zoom" }], "Zoom")), { cam: true, mic: true, app: "Zoom", more: 0 });
    assert.strictEqual(X.micCamWho("Discord", 2, false), "Discord +2"); assert.strictEqual(X.micCamWho("", 0, true), "Camera on");
    assert.strictEqual(X.micCamWho("A very long application name", 0, false).length, 18);
    assert.strictEqual(X.micBar(5, 1, true), 4);
    for (let i = 0; i < 60; i++) { const v = X.micBar(i, i % 6, false); assert.ok(v >= 5 && v <= 22); }
});

test("do not disturb: the looks, the words, the lights, stars clear of the clock and the moon", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={DNDS,normDnd,lights,dndText,stars};", T);
    const X = T.R;
    assert.deepStrictEqual([...X.DNDS], ["sky", "button", "switch", "bell"]);
    assert.strictEqual(X.normDnd("off"), "sky");
    assert.strictEqual(X.lights(3), 3); assert.strictEqual(X.lights(12), 4); assert.strictEqual(X.lights(-1), 0);
    assert.strictEqual(X.dndText(0, false), "Do Not Disturb"); assert.strictEqual(X.dndText(0, true), "Quiet"); assert.strictEqual(X.dndText(3, true), "3 waiting"); assert.strictEqual(X.dndText(120, false), "99+ waiting");
    const st = [...X.stars(200, 38, 3)];
    assert.ok(st.length >= 8, "only " + st.length + " stars");
    for (const s of st) {
        assert.ok(s.x >= 0 && s.x + s.s <= 200 && s.y >= 0 && s.y + s.s <= 38);
        assert.ok(Math.abs(s.x - 100) >= 36, "a star on the clock");
        assert.ok(!(s.x > 150 && s.y > 4 && s.y < 32), "a star on the moon");
    }
    assert.ok(![...X.stars(200, 38, 3)].some(s => s.x < 60 && s.y > 11 && s.y < 28), "a star on the lights");
    assert.strictEqual(X.stars(0, 0, 0).length, 0);
});

test("stay awake: the looks, the time left, how full", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={AWAKES,normAwake,awakeLeft,awakeTill,awakeLevel,awakeMinutes};", T);
    const X = T.R;
    assert.deepStrictEqual([...X.AWAKES], ["cup", "coffee", "button", "ring"]);
    assert.strictEqual(X.normAwake("off"), "cup");
    assert.strictEqual(X.awakeLeft(41.2 * 60000), "42 min"); assert.strictEqual(X.awakeLeft(65 * 60000), "1 h 5 min"); assert.strictEqual(X.awakeLeft(120 * 60000), "2 h"); assert.strictEqual(X.awakeLeft(-5), "0 min");
    assert.strictEqual(X.awakeTill(new Date(2026, 11, 26, 23, 5).getTime()), "23:05");
    assert.strictEqual(X.awakeLevel(0, 0), 1);
    assert.strictEqual(X.awakeLevel(30 * 60000, 60 * 60000), 0.5);
    assert.strictEqual(X.awakeLevel(29.8 * 60000, 60 * 60000), 0.5, "by the half minute");
    assert.strictEqual(X.awakeLevel(0, 60 * 60000), 0.05);
});

test("in progress: the looks, which job shows, its words", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={PROGRESSES,normProgress,progressOf,progressPick,progressValue,progressName,progressBadge,progressBytes};", T);
    const X = T.R, dl = { src: "download", name: "film.mp4", part: -1, bytes: 84e6 }, cp = { src: "copy", name: "disk.iso", part: 0.649, bytes: 1 };
    assert.deepStrictEqual([...X.PROGRESSES], ["bits", "ring", "parcel", "file"]);
    assert.strictEqual(X.normProgress("off"), "bits");
    assert.strictEqual(X.progressPick([], null), null);
    assert.strictEqual(X.progressPick([dl, cp], null), cp, "a true percentage first");
    assert.strictEqual(X.progressPick([dl], null), dl);
    assert.strictEqual(X.progressPick([cp], { kind: "task", title: "Build", progress: 0.2, status: "active" }).name, "Build");
    for (const a of [null, { kind: "task", progress: null }, { kind: "stocks", progress: 0.5 }, { kind: "task", progress: 1, status: "completed" }]) assert.strictEqual(X.progressOf(a), null);
    assert.strictEqual(X.progressValue(cp), "64%"); assert.strictEqual(X.progressValue(dl), "84 MB");
    assert.strictEqual(X.progressValue({ src: "update", part: -1, bytes: 0, count: 12 }), "12 done"); assert.strictEqual(X.progressValue({ part: -1, bytes: 0 }), "…");
    assert.strictEqual(X.progressBytes(1.24e9), "1.2 GB"); assert.strictEqual(X.progressBytes(200), "1 KB");
    assert.strictEqual(X.progressName({ src: "download", name: "" }), "Download"); assert.strictEqual(X.progressBadge(dl), "MP4"); assert.strictEqual(X.progressBadge({ src: "update", name: "a.b" }), "");
});

test("notifications waiting: the looks, who counts, the words, the apps", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={WAITINGS,normWaiting,waits,waitingItem,waitingApps,waitingCount,waitingPretend,waitingReturns,WAITING_MS};", T);
    const X = T.R;
    assert.deepStrictEqual([...X.WAITINGS], ["apps", "message", "clear"]);
    assert.strictEqual(X.normWaiting("off"), "apps");
    assert.ok(X.waits({ urgency: 1 })); assert.ok(X.waits({ urgency: 2, hints: {} }));
    for (const n of [null, { urgency: 0 }, { urgency: 1, transient: true }, { urgency: 1, hints: { transient: true } }]) assert.ok(!X.waits(n));
    const n = { appName: "Chat", summary: "Ada", body: "See <b>you</b><br>at &lt;8&gt;" };
    assert.deepStrictEqual({ ...X.waitingItem(n, true, "i") }, { app: "Chat", who: "Ada", what: "See you at <8>", icon: "i" });
    assert.deepStrictEqual({ ...X.waitingItem(n, false, "") }, { app: "Chat", who: "Chat", what: "New notification", icon: "" }, "previews off: no words");
    assert.strictEqual(X.waitingItem({ appName: "Chat", summary: "Ada" }, true).what, "Chat");
    assert.strictEqual(X.waitingItem({ summary: "" }, true).who, "Notification");
    assert.deepStrictEqual([...X.waitingApps([{ app: "a", n: 1 }, { app: "a", n: 2 }, { app: "b" }, { app: "c" }, { app: "d" }])].map(i => i.app), ["a", "b", "c"]);
    assert.strictEqual(X.waitingApps([{ app: "a", n: 1 }, { app: "a", n: 2 }])[0].n, 1, "the newest of an app");
    assert.strictEqual(X.waitingCount(99), "99"); assert.strictEqual(X.waitingCount(100), "99+");
    assert.strictEqual(X.waitingPretend(5).length, 5);
    assert.strictEqual(X.WAITING_MS, 6000);
    assert.deepStrictEqual([[0, 1], [1, 2], [2, 2], [2, 1], [1, 0]].map(p => X.waitingReturns(p[0], p[1])), [true, true, false, false, false]);
});

test("two or more at once: what sends music to the circle, where a press goes", () => {
    const T = {}; vm.runInNewContext(src + "\nthis.R={besideMusic,tapGoes,FINISHED,FINISHED_MS};", T);
    const X = T.R;
    assert.strictEqual(X.besideMusic({}), false, "music alone keeps the island");
    for (const k of ["meeting", "pomodoro", "micCam", "progress", "hot", "low"]) assert.strictEqual(X.besideMusic({ [k]: true }), true, k);
    for (const k of ["", "clock", "media", "timer", "record"]) assert.strictEqual(X.tapGoes(k, ""), "home", "a press on " + (k || "nothing") + " opens Home");
    for (const f of X.FINISHED) assert.strictEqual(X.tapGoes("clock", f), f);
    assert.strictEqual(X.tapGoes("clock", "nonsense"), "home");
    for (const k of ["alarm", "notif", "call", "osd", "shot"]) assert.strictEqual(X.tapGoes(k, "timer"), "", k + " keeps its own card");
    assert.ok(X.FINISHED_MS >= 20000 && X.FINISHED_MS <= 40000, "20 to 40 seconds");
});
