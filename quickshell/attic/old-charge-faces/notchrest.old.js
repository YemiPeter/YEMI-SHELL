.pragma library
// YEMI-Shell: the resting island (owner, 2026-12-26): when nothing is happening it shows the time and the
// battery, so neither needs the island opened. Four clocks, all built, one shown (Flags.islandRestClock; a
// Settings switch comes later):
//   twotone (1, the default): bright hours, softer minutes, a blinking colon in the accent
//   day     (2): the time with the day under it, small
//   tiles   (3): each digit on its own small sunken tile, flip-clock style
//   light   (4): a thin, larger face, 12-hour, with a small AM / PM
// "off" shows nothing (rosa's empty capsule). The battery sits on the right (Flags.islandRestBattery).
// Tested in tests/js/notchrest.test.js.

var LOOKS = ["twotone", "day", "tiles", "light"];
function normLook(v) { return v === "off" ? "off" : LOOKS.indexOf(v) >= 0 ? v : "twotone"; }

function pad(n) { return n < 10 ? "0" + n : "" + n; }
// The time's parts: 24-hour "14", "32"; 12-hour "2", "32", "PM".
function parts(d) {
    var h = d.getHours(), m = d.getMinutes();
    var h12 = h % 12 === 0 ? 12 : h % 12;
    return { h: pad(h), m: pad(m), h12: String(h12), ampm: h < 12 ? "AM" : "PM" };
}
var DAYS = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
function dayLabel(d) { return DAYS[d.getDay()] + " " + d.getDate(); }
// The four digits for the tiles.
function digits(d) { var p = parts(d); return [p.h.charAt(0), p.h.charAt(1), p.m.charAt(0), p.m.charAt(1)]; }

// The battery: its colour (green charging, red at 15 % or less, else the text colour), and its fill (0..1).
var LOW = 15;
function batteryTint(pct, charging, normal) { return charging ? "#69db7c" : pct <= LOW ? "#ff6b6b" : (normal || "#e8e8ec"); }
function fill(pct) { return Math.max(0, Math.min(1, (+pct || 0) / 100)); }

// ---- music playing on the resting island (owner, 2026-12-26) ----------------------------------------
// Five faces, all built, one shown (Flags.islandRestMusic; "off" leaves rosa's own record and bars):
//   clock  (1, the default): a spinning disc of the cover, the clock, the bars
//   song   (2): the cover (a still square), the title and artist, the bars
//   record (3): a spinning record with a progress ring round it, the title, the bars
//   glow   (4): the island takes the album's colour; a spinning disc, the clock, the bars
//   small  (6): a spinning disc and the bars only
// A round cover is a disc and spins while playing; the square cover (song) stays still.
var MUSIC = ["clock", "song", "record", "glow", "small"];
function normMusic(v) { return v === "off" ? "off" : MUSIC.indexOf(v) >= 0 ? v : "clock"; }
function spins(look) { return look !== "song"; }
// The title on the island: trimmed, at most n letters with an ellipsis; never empty.
function title(t, n) {
    var s = String(t || "").replace(/\s+/g, " ").trim();
    if (!s) return "Playing";
    var max = n || 22;
    return s.length > max ? s.slice(0, max - 1).trim() + "…" : s;
}

// ---- the battery on the resting island (owner, 2026-12-26: bold, the % inside like the iPhone; smart) ---
// Smart battery (Flags.islandRestSmartBattery): hidden most of the time; it pops up for a few seconds when the
// charger goes in or out, each time the level drops past a tens mark (70 %, 60 %...), every 15 minutes, and stays
// while low (20 % or less, not charging). A gesture or key to show it is for later.
var PEEK_MS = 6000;
var PEEK_EVERY_MS = 15 * 60 * 1000;
var SMART_LOW = 20;
function peekFor(prevPct, pct, prevCharging, charging) {
    if (prevPct < 0) return false;                     // the first reading: nothing changed yet
    if (prevCharging !== charging) return true;        // plugged in or out
    return !charging && Math.floor(pct / 10) < Math.floor(prevPct / 10);   // dropped past a tens mark
}
function stays(pct, charging) { return !charging && pct <= SMART_LOW; }
// The number inside the battery: no % sign (it is the battery), never more than 100.
function inside(pct) { return String(Math.max(0, Math.min(100, Math.round(+pct || 0)))); }

// ---- a timer running on the resting island (owner, 2026-12-26) -------------------------------------
// Four faces, all built, one shown (Flags.islandRestTimer; "off" leaves rosa's own):
//   ring   (1, the default): an orange ring round the timer icon empties; the countdown big; the timer's name
//   chip   (2): the clock stays; the timer on an orange chip
//   liquid (3): the island fills with orange liquid that drains as time runs out (flat: a soft wave, a lighter
//               layer behind, bubbles; no 3D)
//   tiles  (4): the countdown on orange flip tiles
// And (6) the last 10 seconds: the island pulses red with the seconds big (Flags.islandRestTimerUrgent).
var TIMERS = ["ring", "chip", "liquid", "tiles"];
function normTimer(v) { return v === "off" ? "off" : TIMERS.indexOf(v) >= 0 ? v : "ring"; }
var URGENT_S = 10;
function urgent(left, running) { return !!running && left > 0 && left <= URGENT_S; }
// "4:32", "1:02:05"
function countdown(sec) {
    var s = Math.max(0, Math.round(+sec || 0)), h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), r = s % 60;
    return (h ? h + ":" + pad(m) : String(m)) + ":" + pad(r);
}
// The countdown's digits for the tiles: "04:32" -> ["0","4","3","2"]; an hour or more shows hours and minutes.
function tileDigits(sec) {
    var s = Math.max(0, Math.round(+sec || 0)), a, b;
    if (s >= 3600) { a = Math.floor(s / 3600); b = Math.floor(s % 3600 / 60); } else { a = Math.floor(s / 60); b = s % 60; }
    var t = pad(Math.min(99, a)) + pad(b);
    return [t.charAt(0), t.charAt(1), t.charAt(2), t.charAt(3)];
}
// The timer's name: its own, but never a borrowed app name.
function timerName(label) {
    var s = String(label || "").trim();
    return !s || /yemi[- ]shell/i.test(s) ? "Timer" : s;
}

// ---- a stopwatch running on the resting island (owner, 2026-12-26) ---------------------------------
// Three faces, all built, one shown (Flags.islandRestStopwatch; "off" leaves rosa's own):
//   ring  (1, the default): a teal ring round the stopwatch icon fills once a minute; the time big
//   chip  (2): the clock stays; the stopwatch on a teal chip
//   tiles (4): the time on teal flip tiles
var STOPWATCHES = ["ring", "chip", "tiles"];
function normStopwatch(v) { return v === "off" ? "off" : STOPWATCHES.indexOf(v) >= 0 ? v : "ring"; }
// How far round the ring is: it fills once a minute and starts again.
function minuteFill(sec) { var s = Math.max(0, +sec || 0); return (s % 60) / 60; }

// ---- a Pomodoro running on the resting island (owner, 2026-12-26) ----------------------------------
// Three faces, all built, one shown (Flags.islandRestPomodoro; "off" shows nothing for it):
//   ring (1, the default): a ring round a brain (a cup on breaks) empties; the time big; four dots count the rounds
//   chip (2): the clock stays; "Focus 18:42" or "Break 4:12" on a chip
//   bar  (4): the icon, the word and the time; a thin bar along the bottom fills
// Focus is coral, breaks are blue. It takes the place of the resting clock and of the music face; a timer comes first.
var POMODOROS = ["ring", "chip", "bar"];
function normPomodoro(v) { return v === "off" ? "off" : POMODOROS.indexOf(v) >= 0 ? v : "ring"; }
function phaseWord(phase) { return phase === "longBreak" ? "Long break" : phase === "break" ? "Break" : "Focus"; }
function isBreak(phase) { return phase === "break" || phase === "longBreak"; }
// Rounds finished in this set (the dots that are full): 0..total-1
function roundsDone(done, total) { var t = Math.max(1, total | 0); return Math.max(0, done | 0) % t; }
// How much of the phase is left, 0..1
function phaseLeft(secs, phaseSecs) { return phaseSecs > 0 ? Math.max(0, Math.min(1, secs / phaseSecs)) : 0; }

// ---- a meeting about to start, on the resting island (owner, 2026-12-26) -----------------------------
// Four faces, all built, one shown (Flags.islandRestMeeting; "off" leaves rosa's left bubble):
//   ring (1, the default): a ring round a video icon fills over the last 5 minutes; "in 4 min" big; the name small
//   join (3): the name, "in 4 min" under it, and a green Join button
//   app  (4): a badge in the app's own colour (Meet, Zoom, Teams...), the name and "in 4 min"
//   big  (5): a big "4" (or "Now"), "min" and the name beside it
// Purple before it starts, green once it has. A tap joins (services/Reminders.qml finds the meeting and its link).
var MEETINGS = ["ring", "join", "app", "big"];
function normMeeting(v) { return v === "off" ? "off" : MEETINGS.indexOf(v) >= 0 ? v : "ring"; }
function minsTo(startMs, nowMs) { return Math.round((startMs - nowMs) / 60000); }
function meetWhen(mins) { return mins > 0 ? "in " + mins + " min" : mins === 0 ? "now" : "started " + (-mins) + " min ago"; }
// The big look's number and the word beside it
function bigParts(mins) { return mins > 0 ? [String(mins), "min"] : mins === 0 ? ["Now", "starting"] : [String(-mins), "min in"]; }
// The meeting app from its link: its name and colour
function meetApp(link) {
    var s = String(link || "").toLowerCase();
    if (s.indexOf("meet.google.") >= 0) return { name: "Meet", color: "#00897b" };
    if (s.indexOf("zoom.us") >= 0) return { name: "Zoom", color: "#2d8cff" };
    if (s.indexOf("teams.microsoft.") >= 0 || s.indexOf("teams.live.") >= 0) return { name: "Teams", color: "#5b5fc7" };
    if (s.indexOf("webex.") >= 0) return { name: "Webex", color: "#00a0d1" };
    if (s.indexOf("jit.si") >= 0) return { name: "Jitsi", color: "#1d76ba" };
    return { name: "Meeting", color: "#9775fa" };
}

// ---- plugged in: charging or full, on the resting island (owner, 2026-12-26) -------------------------
// Five faces, all built, one shown (Flags.islandRestCharge; "off" leaves the resting clock):
//   bolt    (1, the default): the clock and a green bolt (a tick when full)
//   battery (2): the clock and the bold battery filling green
//   ring    (3): a green ring round a bolt fills to the level; "74%" big, "charging" ("Full · you can unplug")
//   liquid  (4): the island fills with green liquid up to the level, bubbles rising (3D later, with the cards);
//                the clock and the level on top
//   time    (5): a bolt, the level and "full in 38 min" ("Charged" when full)
var CHARGES = ["bolt", "battery", "ring", "liquid", "time"];
function normCharge(v) { return v === "off" ? "off" : CHARGES.indexOf(v) >= 0 ? v : "bolt"; }
function isFull(pct, fullState) { return !!fullState || Math.round(+pct || 0) >= 100; }
// "full in 38 min", "full in 1 h 05"; "" when not known
function toFull(secs) {
    var s = Math.round(+secs || 0);
    if (s <= 0) return "";
    var m = Math.max(1, Math.round(s / 60));
    return m < 60 ? "full in " + m + " min" : "full in " + Math.floor(m / 60) + " h " + pad(m % 60);
}

// ---- low battery on the resting island (owner, 2026-12-26: "the same ones I took for the charging") ---------
// The charge faces again (CHARGES, Flags.islandRestLow; "off" leaves the resting clock), on battery at 20 % or less:
// amber, red at 10 % or less; a battery-alert icon in place of the bolt; "plug in soon"; the time left.
var LOW_PCT = 20, CRIT_PCT = 10;
function isLow(pct, onBattery) { return !!onBattery && Math.round(+pct || 0) <= LOW_PCT; }
function lowTint(pct) { return Math.round(+pct || 0) <= CRIT_PCT ? "#ff6b6b" : "#ffa94d"; }
// "48 min left", "1 h 20 left"; "" when not known
function toEmpty(secs) {
    var s = Math.round(+secs || 0);
    if (s <= 0) return "";
    var m = Math.max(1, Math.round(s / 60));
    return (m < 60 ? m + " min" : Math.floor(m / 60) + " h " + pad(m % 60)) + " left";
}

// ---- running hot on the resting island (owner, 2026-12-26: "2, 3, 4 and 5") ---------------------------------------
// chip (default: the clock and a flame with the degrees), gauge, embers (HeatBack behind the clock), fan;
// Flags.islandRestHot, "off" leaves the resting clock. Amber from HOT, red from VERY_HOT.
var HOTS = ["chip", "gauge", "embers", "fan"];
var HOT = 85, VERY_HOT = 95, COOLED = 78, HOT_READS = 3;
function normHot(v) { return HOTS.indexOf(v) >= 0 ? v : "chip"; }
// one reading: hot after HOT_READS hot readings in a row, cool again only below COOLED
function heatStep(prev, temp) {
    var t = +temp || 0, high = t >= HOT ? ((prev && prev.high) || 0) + 1 : 0;
    return { hot: prev && prev.hot ? t >= COOLED : high >= HOT_READS, high: high };
}
function veryHot(temp) { return Math.round(+temp || 0) >= VERY_HOT; }
function heatTint(temp) { return veryHot(temp) ? "#ff6b6b" : "#ffa94d"; }
function heatWord(temp) { return veryHot(temp) ? "too hot" : "running hot"; }
function degrees(temp) { return Math.round(+temp || 0) + "\u00b0"; }
// the gauge: 50 degrees empty, 100 full
function heatFill(temp) { return Math.max(0, Math.min(1, ((+temp || 0) - 50) / 50)); }
function fanText(rpm, hasFan) { return !hasFan ? "" : rpm > 0 ? "fan " + Math.round(rpm / 100) * 100 : "fan off"; }
// degrees the fan icon turns each step (25 a second): still when off, quicker with the real fan
function fanTurn(rpm, max) { return rpm > 0 ? 6 + 24 * Math.min(1, rpm / (max || 5000)) : 0; }

// ---- screen recording on the resting island (owner, 2026-12-26: "1, 2, 3, 5") --------------------------------------
// stop (default: the time and a Stop key), dot, chip (the clock stays), camcorder; Flags.islandRestRecord, "off" leaves
// rosa's small icon.
var RECORDS = ["stop", "dot", "chip", "camcorder"];
function normRecord(v) { return RECORDS.indexOf(v) >= 0 ? v : "stop"; }
// "2:14", "1:02:14"
function recTime(secs) {
    var s = Math.max(0, Math.floor(+secs || 0)), h = Math.floor(s / 3600);
    return h ? h + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60) : Math.floor(s / 60) + ":" + pad(s % 60);
}
// the camcorder's long counter: "00:02:14"
function tape(secs) { var s = Math.max(0, Math.floor(+secs || 0)); return pad(Math.floor(s / 3600)) + ":" + pad(Math.floor(s / 60) % 60) + ":" + pad(s % 60); }

// ---- the camera or the mic in use, on the resting island (owner, 2026-12-26: "1, 2, 4, 5") --------------------------
// who (default), badges, capsule, mute; Flags.islandRestMicCam, "off" leaves only the small privacy dot.
var MICCAMS = ["who", "badges", "capsule", "mute"];
function normMicCam(v) { return MICCAMS.indexOf(v) >= 0 ? v : "who"; }
var APP_NAMES = { chrome: "Chrome", chromium: "Chromium", brave: "Brave", msedge: "Edge", "zen-bin": "Zen", obs: "OBS", vlc: "VLC", mpv: "mpv" };
// a process name as a person would write it: "firefox-bin\n" -> "Firefox"
function appName(raw) {
    var s = String(raw || "").trim().replace(/^\./, "");
    if (APP_NAMES[s.toLowerCase()]) return APP_NAMES[s.toLowerCase()];
    s = s.replace(/-(bin|wrapped|desktop)$/i, "").replace(/-+/g, " ");
    return s ? s[0].toUpperCase() + s.slice(1) : "";
}
// PipeWire's list ([{kind, app}]) and a camera opened directly -> { cam, mic, app, more }; a camera app is named first
function micCamInfo(details, directCam) {
    var cams = [], mics = [], all = [];
    (details || []).forEach(function (d) { if (d.kind === "camera") cams.push(appName(d.app)); else if (d.kind === "mic") mics.push(appName(d.app)); });
    if (directCam && !cams.length) cams.push(directCam);
    cams.concat(mics).forEach(function (a) { if (a && all.indexOf(a) < 0) all.push(a); });
    return { cam: cams.length > 0, mic: mics.length > 0, app: all[0] || "", more: Math.max(0, all.length - 1) };
}
function micCamPretend(what) { return { cam: what !== "mic", mic: what !== "cam", app: "Test app", more: 0 }; }
// "Discord", "Google Meet +1", a long name cut short; no name: what is on
function micCamWho(app, more, cam) {
    var a = String(app || "") || (cam ? "Camera on" : "Mic on");
    if (a.length > 18) a = a.slice(0, 17).trim() + "…";
    return more > 0 ? a + " +" + more : a;
}
// one voice bar's height at a step (flat when muted)
function micBar(step, i, muted) { return muted ? 4 : 5 + 17 * Math.abs(Math.sin(step * 0.55 + i * 1.9) * Math.cos(step * 0.21 + i * 0.7)); }

// ---- Do Not Disturb on the resting island (owner, 2026-12-26: "3, 4, 5, 6") -----------------------------------------
// sky (default), button, switch, bell; Flags.islandRestDnd, "off" keeps the resting clock.
var DNDS = ["sky", "button", "switch", "bell"];
function normDnd(v) { return DNDS.indexOf(v) >= 0 ? v : "sky"; }
var SKY_SIDE = 62;       // the room each side of the clock, for the lights and the moon
function lights(held) { return Math.max(0, Math.min(4, Math.round(+held || 0))); }
function dndText(held, short) { return held > 0 ? (held > 99 ? "99+" : Math.round(held)) + " waiting" : short ? "Quiet" : "Do Not Disturb"; }
// where the stars go: the same every time for a size, spread evenly; never over the clock, the lights (left, only when
// there are some) or the moon (right)
function stars(w, h, held) {
    var out = [];
    if (!(w > 0 && h > 0)) return out;
    for (var i = 1; i < 60 && out.length < 24; i++) {
        var x = 3 + (i * 0.618034 % 1) * (w - 8), y = 2 + (i * 0.754878 % 1) * (h * 0.84 - 2);
        var clock = Math.abs(x - w / 2) < 36, light = held > 0 && x < w * 0.34 && y > h * 0.26 && y < h * 0.76, moon = x > w - 50 && y > h * 0.08 && y < h * 0.88;
        if (!clock && !light && !moon) out.push({ x: x, y: y, s: 1 + (i * 7 % 4) * 0.4, o: 0.45 + (i % 4) * 0.17 });
    }
    return out;
}

// ---- Stay awake on the resting island (owner, 2026-12-26: "1, 3, 5, 6") ---------------------------------------------
// cup (default), coffee, button, ring; Flags.islandRestAwake, "off" keeps the resting clock.
var AWAKES = ["cup", "coffee", "button", "ring"];
function normAwake(v) { return AWAKES.indexOf(v) >= 0 ? v : "cup"; }
function awakeMinutes(ms) { return Math.max(0, Math.ceil((+ms || 0) / 60000)); }
function awakeLeft(ms) { var m = awakeMinutes(ms); return m >= 60 ? Math.floor(m / 60) + " h" + (m % 60 ? " " + m % 60 + " min" : "") : m + " min"; }
function awakeTill(end) { var p = parts(new Date(end)); return p.h + ":" + p.m; }
// how full: the time left of the time chosen; full with no end time. By the half minute, so it is not redrawn every second.
function awakeLevel(left, total) {
    if (!(total > 0)) return 1;
    return Math.max(0.05, Math.min(1, Math.ceil(left / 30000) * 30000 / total));
}

// ---- Something in progress on the resting island (owner, 2026-12-26: "3, 4, 5, 6") ----------------------------------
// bits (default), ring, parcel, file; Flags.islandRestProgress, "off" keeps the resting clock.
// A job: { src: download | copy | update | app, name, part: 0..1 or -1 (not known), bytes, count }
var PROGRESSES = ["bits", "ring", "parcel", "file"];
function normProgress(v) { return PROGRESSES.indexOf(v) >= 0 ? v : "bits"; }
// an app's shelf activity as a job: only a running one with a number
function progressOf(a) {
    if (!a || (a.kind !== "download" && a.kind !== "task") || typeof a.progress !== "number" || (a.status && a.status !== "active")) return null;
    return { src: "app", name: a.title || "", part: Math.max(0, Math.min(1, a.progress)), bytes: 0, down: a.kind === "download" };
}
// the one shown: an app's own first, then one with a true percentage, then the first
function progressPick(jobs, activity) {
    var own = progressOf(activity), list = jobs || [];
    if (own) return own;
    for (var i = 0; i < list.length; i++) if (list[i].part >= 0) return list[i];
    return list.length ? list[0] : null;
}
function progressPretend(percent) { return { src: "download", name: "holiday.zip", part: percent >= 0 ? Math.min(1, percent / 100) : -1, bytes: 84e6 }; }
function progressBytes(b) {
    b = +b || 0;
    return b >= 1e9 ? (b / 1e9).toFixed(1) + " GB" : b >= 1e6 ? Math.round(b / 1e6) + " MB" : Math.max(1, Math.round(b / 1e3)) + " KB";
}
function progressValue(j) { return j.part >= 0 ? Math.floor(j.part * 100) + "%" : j.count > 0 ? j.count + " done" : j.bytes > 0 ? progressBytes(j.bytes) : "…"; }
function progressName(j) { return j.name || ({ copy: "Copying", update: "Updates", app: "Working" })[j.src] || "Download"; }
function progressBadge(j) { var m = /\.([A-Za-z0-9]{1,4})$/.exec(j.src === "update" || j.src === "app" ? "" : j.name || ""); return m ? m[1].toUpperCase() : ""; }
function progressGlyph(j) { return j.src === "copy" ? "\u{f018f}" : j.src === "update" ? "\u{f06b0}" : j.src === "app" && !j.down ? "\u{f0493}" : "\u{f0045}"; }

// ---- Notifications waiting on the resting island (owner, 2026-12-27: "1, 3, and 6") ---------------------------------
// apps (default), message, clear; Flags.islandRestWaiting, "off" keeps the resting clock.
// An item, newest first: { app, who, what, icon: a picture's address or "", glyph: a drawn one instead (samples) }
var WAITINGS = ["apps", "message", "clear"];
function normWaiting(v) { return WAITINGS.indexOf(v) >= 0 ? v : "apps"; }
// one that says itself it need not be kept ("copied", "volume 40 %") is not waiting for anybody
function waits(n) { return !!n && n.transient !== true && !(n.hints && n.hints.transient) && n.urgency !== 0; }
function waitingItem(n, preview, icon) {
    var one = function (t) { return String(t || "").replace(/<[^>]*>/g, " ").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"").replace(/&#39;/g, "'").replace(/&amp;/g, "&").replace(/\s+/g, " ").trim(); };
    var app = one(n.appName) || "Notification", who = one(n.summary);
    if (!preview) return { app: app, who: app, what: "New notification", icon: icon || "" };
    return { app: app, who: who || app, what: one(n.body) || (who && who !== app ? app : "New notification"), icon: icon || "" };
}
// the newest item of each app, at most three apps
function waitingApps(items) {
    var out = [], seen = {};
    for (var i = 0; i < items.length && out.length < 3; i++) if (!seen["a:" + items[i].app]) { seen["a:" + items[i].app] = true; out.push(items[i]); }
    return out;
}
// how long the island shows them (owner: "a few seconds"), and what brings them back: one more, never one fewer
var WAITING_MS = 6000;
function waitingReturns(before, now) { return now > before; }
function waitingCount(n) { return n > 99 ? "99+" : String(n); }
function waitingPretend(n) {
    var one = [{ app: "Discord", who: "Ada", what: "See you at eight?" }, { app: "Mail", who: "Weekly report", what: "Here are this week's numbers" }, { app: "Calendar", who: "Team sync", what: "In 10 minutes" }], out = [];
    for (var i = 0; i < Math.min(120, n); i++) out.push(one[i % 3]);
    return out;
}

// ---- Two or more at once on the resting island (owner, 2026-12-27) ---------------------------------------------------
// Music moves to the round circle beside the island while something else is running. A press on the island opens Home;
// for FINISHED_MS after something has finished it opens that thing instead. Pop-ups and calls keep their own card ("").
var FINISHED_MS = 30000;
var FINISHED = ["timer", "stopwatch", "pomodoro", "record"];   // each is a tool on the Extensions page
function besideMusic(s) { return !!(s.meeting || s.pomodoro || s.micCam || s.progress || s.hot || s.low); }
function tapGoes(kind, finished) {
    if (["", "clock", "media", "timer", "record"].indexOf(kind) < 0) return "";
    return FINISHED.indexOf(finished) >= 0 ? finished : "home";
}
