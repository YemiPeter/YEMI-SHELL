// Rosa's island dashboard in the NotchBar design (docs/ISLAND-DASHBOARD.md). Pure logic, tested in
// tests/js/notchhome.test.js.
.pragma library

// The open Home page at uiScale 1 (the NotchBar reference: about 46% of the screen wide and 41% tall;
// this is that on 1920x1080, a little shorter).
var WIDTH = 800;
var HEIGHT = 368;
var HEADER = 30;

// Lucide icons (ISC licence), lucide-react 0.525.0, 24x24 outline paths.
var ICONS = {
    home: "M15 21v-8a1 1 0 0 0-1-1h-4a1 1 0 0 0-1 1v8M3 10a2 2 0 0 1 .709-1.528l7-5.999a2 2 0 0 1 2.582 0l7 5.999A2 2 0 0 1 21 10v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z",
    settings: "M12.22 2h-.44a2 2 0 0 0-2 2v.18a2 2 0 0 1-1 1.73l-.43.25a2 2 0 0 1-2 0l-.15-.08a2 2 0 0 0-2.73.73l-.22.38a2 2 0 0 0 .73 2.73l.15.1a2 2 0 0 1 1 1.72v.51a2 2 0 0 1-1 1.74l-.15.09a2 2 0 0 0-.73 2.73l.22.38a2 2 0 0 0 2.73.73l.15-.08a2 2 0 0 1 2 0l.43.25a2 2 0 0 1 1 1.73V20a2 2 0 0 0 2 2h.44a2 2 0 0 0 2-2v-.18a2 2 0 0 1 1-1.73l.43-.25a2 2 0 0 1 2 0l.15.08a2 2 0 0 0 2.73-.73l.22-.39a2 2 0 0 0-.73-2.73l-.15-.08a2 2 0 0 1-1-1.74v-.5a2 2 0 0 1 1-1.74l.15-.09a2 2 0 0 0 .73-2.73l-.22-.38a2 2 0 0 0-2.73-.73l-.15.08a2 2 0 0 1-2 0l-.43-.25a2 2 0 0 1-1-1.73V4a2 2 0 0 0-2-2zM9 12a3 3 0 1 0 6 0a3 3 0 1 0 -6 0z",
    chevronLeft: "M15 18l-6-6 6-6",
    chevronRight: "M9 18l6-6-6-6",
    // Filled media controls (24x24).
    play: "M7 4.5v15a1 1 0 0 0 1.5.87l12.5-7.5a1 1 0 0 0 0-1.74L8.5 3.63A1 1 0 0 0 7 4.5z",
    pause: "M6 4h4v16H6zM14 4h4v16h-4z",
    previous: "M19 5.5v13a1 1 0 0 1-1.55.83L9 13.7V18a1 1 0 0 1-2 0V6a1 1 0 0 1 2 0v4.3l8.45-5.63A1 1 0 0 1 19 5.5z",
    next: "M5 5.5v13a1 1 0 0 0 1.55.83L15 13.7V18a1 1 0 0 0 2 0V6a1 1 0 0 0-2 0v4.3L6.55 4.67A1 1 0 0 0 5 5.5z",
    cloudSun: "M12 2v2M4.93 4.93l1.41 1.41M20 12h2M19.07 4.93l-1.41 1.41M15.947 12.65a4 4 0 0 0-5.925-4.128M13 22H7a5 5 0 1 1 4.9-6H13a3 3 0 0 1 0 6Z",
    calendarDays: "M8 2v4M16 2v4M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM3 10h18",
    video: "M16 13l5.223 3.482a.5.5 0 0 0 .777-.416V7.87a.5.5 0 0 0-.752-.432L16 10.5M4 6h10a2 2 0 0 1 2 2v8a2 2 0 0 1-2 2H4a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2z",
    timer: "M10 2L14 2M12 14L15 11M4 14a8 8 0 1 0 16 0a8 8 0 1 0 -16 0z",
    x: "M18 6L6 18M6 6l12 12",
    wifi: "M12 20h.01M2 8.82a15 15 0 0 1 20 0M5 12.859a10 10 0 0 1 14 0M8.5 16.429a5 5 0 0 1 7 0",
    bluetooth: "M7 7l10 10-5 5V2l5 5L7 17",
    sound: "M11 4.702a.705.705 0 0 0-1.203-.498L6.413 7.587A1.4 1.4 0 0 1 5.416 8H3a1 1 0 0 0-1 1v6a1 1 0 0 0 1 1h2.416a1.4 1.4 0 0 1 .997.413l3.383 3.384A.705.705 0 0 0 11 19.298zM16 9a5 5 0 0 1 0 6M19.364 18.364a9 9 0 0 0 0-12.728",
    dnd: "M10.268 21a2 2 0 0 0 3.464 0M17 17H4a1 1 0 0 1-.74-1.673C4.59 13.956 6 12.499 6 8a6 6 0 0 1 .258-1.742M2 2l20 20M8.668 3.01A6 6 0 0 1 18 8c0 2.687.77 4.653 1.707 6.05",
    lock: "M5 11h14a2 2 0 0 1 2 2v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-7a2 2 0 0 1 2-2zM7 11V7a5 5 0 0 1 10 0v4",
    power: "M12 2v10M18.4 6.6a9 9 0 1 1-12.77.04",
    calendar: "M8 2v4M16 2v4M5 4h14a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2zM3 10h18",
    plus: "M5 12h14M12 5v14",
    pencil: "M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z",
    trash: "M3 6h18M19 6v14c0 1-1 2-2 2H7c-1 0-2-1-2-2V6M8 6V4c0-1 1-2 2-2h4c1 0 2 1 2 2v2",
    mapPin: "M20 10c0 4.993-5.539 10.193-7.399 11.799a1 1 0 0 1-1.202 0C9.539 20.193 4 14.993 4 10a8 8 0 0 1 16 0M12 7a3 3 0 1 0 0 6a3 3 0 1 0 0-6z",
    stats: "M22 12h-2.48a2 2 0 0 0-1.93 1.46l-2.35 8.36a.25.25 0 0 1-.48 0L9.24 2.18a.25.25 0 0 0-.48 0l-2.35 8.36A2 2 0 0 1 4.49 12H2"
};

function px(v, u) {
    return Math.round(v * (u > 0 ? u : 1));
}

// Battery pill text: "57%", or "" with no battery. UPower gives 0..1 or 0..100 depending on the device.
function batteryLabel(available, fraction) {
    if (!available) return "";
    var n = Number(fraction) || 0;
    var p = n <= 1 ? n * 100 : n;
    return Math.max(0, Math.min(100, Math.round(p))) + "%";
}

// ---- Step 2: smart reveal of the right-hand buttons ------------------------------------------------
// The buttons that hide behind the arrow, nearest the arrow first. They slide out in this order and
// tuck back in the reverse order. Settings, Stats (its card), then the owner's quick buttons
// (2026-12-23): Wi-Fi, Bluetooth and Sound open the Settings window on that page, Do not disturb
// toggles the shell's DND, Lock locks the screen.
var HIDDEN = ["settings", "stats", "calendar", "wifi", "bluetooth", "sound", "dnd", "lock", "power"];   // power: the island's Power card (owner, 2026-12-26)

// The Settings window page each quick button opens ("" = its first page).
var SETTINGS_PAGE = { settings: "", wifi: "wifi", bluetooth: "bluetooth", sound: "sound" };

function settingsPage(id) {
    return Object.prototype.hasOwnProperty.call(SETTINGS_PAGE, id) ? SETTINGS_PAGE[id] : null;
}
// How long the cursor may be away before they tuck back in, and the time between two buttons.
var HIDE_DELAY = 600;
var STAGGER = 50;      // nine buttons out in 450 ms (owner, 2026-12-26: Power added)

// Shown when the arrow pinned them open, or while the cursor is near.
// held: the arrow just closed them; the cursor near does not bring them back until it has left.
function revealed(pinned, near, held) {
    return !!pinned || (!!near && !held);
}

// A tap on the arrow (owner, 2026-12-23): out -> in at once, held in while the cursor stays near;
// in (held, cursor on the arrow) -> out again, until the cursor leaves. Nothing is pinned: leaving the
// corner always closes them. Returns the new { pinned, held }.
function arrowTap(revealedNow) {
    return { pinned: false, held: !!revealedNow };
}

// The reveal level runs from 0 (all hidden) to HIDDEN.length (all out); button i (0 = nearest the
// arrow) is out once the level has passed it. Animating the level one way then the other gives the
// one-by-one slide out and the reverse tuck in.
function shownAt(level, index) {
    return Number(level) > index + 0.5;
}

function levelFor(isRevealed) {
    return isRevealed ? HIDDEN.length : 0;
}

// Duration of a full slide out or tuck in.
function sweepMs() {
    return HIDDEN.length * STAGGER;
}

// ---- Step 3: Home, left column (now playing and the month calendar) --------------------------------
var MONTHS = ["January", "February", "March", "April", "May", "June", "July", "August", "September",
              "October", "November", "December"];
// Sunday first, like the reference.
var WEEKDAYS = ["S", "M", "T", "W", "T", "F", "S"];

function pad2(n) {
    return (n < 10 ? "0" : "") + n;
}

// "2026-10-31" (month is 0-based, as in JavaScript dates). Out-of-range months/days roll over.
function isoDate(year, month, day) {
    var d = new Date(year, month, day);
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
}

function monthTitle(year, month) {
    var d = new Date(year, month, 1);
    return MONTHS[d.getMonth()] + " " + d.getFullYear();
}

// The month `delta` months from (year, month): { year, month }.
function shiftMonth(year, month, delta) {
    var d = new Date(year, month + delta, 1);
    return { year: d.getFullYear(), month: d.getMonth() };
}

// Six weeks of cells for a month view, Sunday first: { day, iso, inMonth, isToday }. Days of the
// months before and after fill the first and last rows (shown dimmed).
function monthGrid(year, month, todayIso) {
    var first = new Date(year, month, 1);
    var start = 1 - first.getDay();
    var cells = [];
    for (var i = 0; i < 42; i++) {
        var d = new Date(year, month, start + i);
        var iso = d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
        cells.push({ day: d.getDate(), iso: iso, inMonth: d.getMonth() === ((month % 12) + 12) % 12, isToday: iso === todayIso });
    }
    return cells;
}

// The days among `cells` that have an event (the pill's Events: { date, endDate } as "YYYY-MM-DD";
// an event may cover several days). Returns { iso: true }.
function eventDays(events, cells) {
    var out = {};
    var list = events || [];
    for (var i = 0; i < cells.length; i++) {
        var iso = cells[i].iso;
        for (var j = 0; j < list.length; j++) {
            var e = list[j];
            if (!e || !e.date) continue;
            var last = e.endDate && e.endDate.length > 0 ? e.endDate : e.date;
            if (iso >= e.date && iso <= last) { out[iso] = true; break; }
        }
    }
    return out;
}

// Now playing text: the track, or a quiet placeholder with no player.
function trackTitle(player) {
    return player && player.trackTitle ? String(player.trackTitle) : "Nothing playing";
}

function trackArtist(player) {
    if (!player) return "";
    var a = player.trackArtist;
    if (Array.isArray(a)) a = a.join(", ");
    return a ? String(a) : (player.identity ? String(player.identity) : "");
}

// ---- Step 4: Home, middle column (weather and Up Next) ---------------------------------------------
// Weather line under the condition: "Lagos · H 31° L 22°" (parts left out when unknown).
function weatherLine(city, high, low) {
    var parts = [];
    if (city) parts.push(String(city));
    var hl = [];
    if (high !== undefined && high !== null && isFinite(Number(high))) hl.push("H " + Math.round(Number(high)) + "°");
    if (low !== undefined && low !== null && isFinite(Number(low))) hl.push("L " + Math.round(Number(low)) + "°");
    if (hl.length) parts.push(hl.join(" "));
    return parts.join(" · ");
}

function tempLabel(c, available) {
    return available ? Math.round(Number(c) || 0) + "°" : "--";
}

// Colours of the bars beside Up Next events, in turn (the reference: purple, green, blue).
var EVENT_COLOURS = ["#c084fc", "#4ade80", "#60a5fa", "#fb923c"];

// "14:21" -> minutes since midnight, or -1 for an all-day event.
function minutesOf(hhmm) {
    var m = /^(\d{1,2}):(\d{2})$/.exec(String(hhmm || ""));
    return m ? Number(m[1]) * 60 + Number(m[2]) : -1;
}

// 12-hour clock like the reference: "2:21 PM".
function clock12(minutes) {
    var h = Math.floor(minutes / 60), m = minutes % 60;
    return ((h % 12) || 12) + ":" + pad2(m) + " " + (h < 12 ? "AM" : "PM");
}

// A meeting link in an event's text (Meet, Zoom, Teams, Jitsi, Webex, or any https link): the URL, or "".
function meetingLink(text) {
    var m = /(https?:\/\/[^\s]+)/.exec(String(text || ""));
    return m ? m[1].replace(/[).,;]+$/, "") : "";
}

// The event's title: its text without the link.
function eventTitle(text) {
    var t = String(text || "").replace(/https?:\/\/[^\s]+/g, "").replace(/\s+/g, " ").trim();
    return t || "Event";
}

// Days between two "YYYY-MM-DD" dates (b - a).
function dayDiff(a, b) {
    var pa = a.split("-"), pb = b.split("-");
    var da = Date.UTC(+pa[0], +pa[1] - 1, +pa[2]), db = Date.UTC(+pb[0], +pb[1] - 1, +pb[2]);
    return Math.round((db - da) / 86400000);
}

var WEEKDAY_SHORT = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];

// When an event is, as the reference writes it: "In 4 min · 2:21 PM", "Now", "5:17 PM", "All day",
// "Tomorrow, 10:17 AM", "Mon 28, 10:17 AM".
function whenLabel(e, todayIso, nowMin) {
    var start = minutesOf(e.time), end = minutesOf(e.endTime);
    var days = dayDiff(todayIso, e.date);
    var time = start < 0 ? "All day" : clock12(start);
    if (days <= 0) {
        if (start < 0) return "All day";
        if (start <= nowMin) return "Now";
        var mins = start - nowMin;
        return mins <= 60 ? "In " + mins + " min · " + time : time;
    }
    if (days === 1) return "Tomorrow, " + time;
    var p = e.date.split("-");
    var d = new Date(+p[0], +p[1] - 1, +p[2]);
    return WEEKDAY_SHORT[d.getDay()] + " " + d.getDate() + ", " + time;
}

// The next few events from now: not yet ended, soonest first, at most `max` (3 by default). Each is
// { title, when, link, colour }. Multi-day events count while any of their days is today or later.
function upNext(events, todayIso, nowMin, max) {
    var limit = max || 3;
    var list = [];
    var src = events || [];
    for (var i = 0; i < src.length; i++) {
        var e = src[i];
        if (!e || !e.date) continue;
        var last = e.endDate && e.endDate.length > 0 ? e.endDate : e.date;
        if (last < todayIso) continue;
        if (e.date <= todayIso && last === todayIso) {
            var end = minutesOf(e.endTime), start = minutesOf(e.time);
            var over = end >= 0 ? end <= nowMin : (start >= 0 && start + 60 <= nowMin);
            if (over) continue;
        }
        list.push(e);
    }
    list.sort(function (a, b) {
        var da = a.date < todayIso ? todayIso : a.date, db = b.date < todayIso ? todayIso : b.date;
        if (da !== db) return da < db ? -1 : 1;
        return minutesOf(a.time) - minutesOf(b.time);
    });
    var out = [];
    for (var j = 0; j < list.length && out.length < limit; j++) {
        var ev = list[j];
        var shown = ev.date < todayIso ? Object.assign({}, ev, { date: todayIso }) : ev;
        out.push({ title: eventTitle(ev.text), when: whenLabel(shown, todayIso, nowMin), link: meetingLink(ev.text),
                   colour: ev.colour || EVENT_COLOURS[out.length % EVENT_COLOURS.length] });
    }
    return out;
}

// The weather picture for a WMO code, from Quickintosh's colour set (qi/island-shelf/icons/weather/).
function weatherIcon(code, isDay) {
    var c = Number(code);
    var day = isDay !== false;
    if (c === 0 || c === 1) return day ? "clear-day.png" : "clear-night.png";
    if (c === 2) return day ? "partly-day.png" : "partly-night.png";
    if (c === 3) return "overcast.png";
    if (c === 45 || c === 48) return "fog.png";
    if (c >= 51 && c <= 57) return "drizzle.png";
    if (c === 66 || c === 67) return "sleet.png";
    if ((c >= 61 && c <= 65) || (c >= 80 && c <= 82)) return "rain.png";
    if ((c >= 71 && c <= 77) || c === 85 || c === 86) return "snow.png";
    if (c === 96 || c === 99) return "hail.png";
    if (c >= 95) return "thunder.png";
    return "overcast.png";
}

// ---- Step 5: Home, right column (timer) -------------------------------------------------------------
// The quick timer chips, in minutes, as in the reference.
var TIMER_CHIPS = [5, 15, 25];

function chipLabel(minutes) {
    return minutes + "m";
}

// What the timer area shows for rosa's soonest timer: "idle" (the chips), "running", "paused" or
// "ringing" (time's up).
function timerState(t) {
    if (!t) return "idle";
    if (t.ringing) return "ringing";
    return t.running ? "running" : "paused";
}

// "mm:ss" (or "h:mm:ss") for seconds left.
function countdown(seconds) {
    var s = Math.max(0, Math.round(Number(seconds) || 0));
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60), sec = s % 60;
    return h > 0 ? h + ":" + pad2(m) + ":" + pad2(sec) : pad2(m) + ":" + pad2(sec);
}

// ---- Step 5: the Claude usage glance ---------------------------------------------------------------
// Claude Code hands its usage limits to a status-line script (rate_limits.five_hour / seven_day:
// used_percentage, resets_at); scripts/claude-usage-statusline.sh saves them to
// ~/.cache/yemi-shell/claude-usage.json, which the ring reads. resets_at may be epoch seconds or an
// ISO date.
function epochOf(v) {
    if (v === null || v === undefined || v === "") return NaN;
    if (typeof v === "number") return v > 1e12 ? v / 1000 : v;
    var n = Number(v);
    if (isFinite(n)) return n > 1e12 ? n / 1000 : n;
    var t = Date.parse(String(v));
    return isFinite(t) ? t / 1000 : NaN;
}

// "2h 24m left", "35m left", "<1m left".
function leftLabel(seconds) {
    var s = Math.max(0, Math.floor(seconds));
    var h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
    if (h > 0) return h + "h " + m + "m left";
    if (m > 0) return m + "m left";
    return "<1m left";
}

function pctOf(win, nowSec) {
    if (!win) return -1;
    var p = Number(win.used_percentage);
    if (!isFinite(p)) return -1;
    var r = epochOf(win.resets_at);
    // A window that has reset since the numbers were saved starts again at 0.
    if (isFinite(r) && r <= nowSec) return 0;
    return Math.max(0, Math.min(100, Math.round(p)));
}

// What the ring shows from the saved file's text: { available, session, sessionLeft, weekly } with
// percentages 0..100 (-1 = unknown).
function usageView(text, nowSec) {
    var d;
    try { d = JSON.parse(String(text || "")); } catch (e) { return { available: false }; }
    var rl = d && (d.rate_limits || d);
    if (!rl || (!rl.five_hour && !rl.seven_day)) return { available: false };
    var session = pctOf(rl.five_hour, nowSec), weekly = pctOf(rl.seven_day, nowSec);
    var r = rl.five_hour ? epochOf(rl.five_hour.resets_at) : NaN;
    var left = isFinite(r) && r > nowSec ? leftLabel(r - nowSec) : (rl.five_hour ? "window reset" : "");
    return { available: session >= 0 || weekly >= 0, session: session, sessionLeft: left, weekly: weekly };
}

// ---- Step 6: views (Home, Stats) and their sizes -------------------------------------------------
// The island morphs between these sizes (at uiScale 1); rosa's dashboard sizes its body from here.
// Home in the island's one design (layout A, owner 2026-12-24): six lifted cards. Their content sits
// CARD_PAD inside, the cards CARD_GAP apart; the left and middle columns' card widths, the music and
// weather cards' height and the month grid's row height. Home grows HOME_GROW taller than before so the
// padding fits without squeezing anything.
var CARD_PAD = 10, CARD_GAP = 10;
// rosa's page frame sits 16 px in, the island's size leaves 22: the page moves down the difference
var FRAME_NUDGE = (44 - 2 * 16) / 2;
var HOME_COLS = { left: 260, middle: 244 };
var HOME_ROWS = { top: 120, cell: 19 };
var HOME_GROW = 34;
// The Calendar card (layout B, owner 2026-12-25): the month card's width, the date card's height.
var CAL_CARDS = { month: 400, tile: 120 };

var VIEWS = {
    // `margin` as on the widget strip: rosa's 22 px page margins do not scale, so the cards always fit
    home: { width: WIDTH, height: HEIGHT + HOME_GROW, margin: 44 },
    // the owner's mix (2026-12-24), a little bigger than Home (owner): about a tenth wider, an eighth taller
    stats: { width: 880, height: 416, margin: 44 },   // margins fixed, as Home (2026-12-25)
    // C1 (owner, 2026-12-23): the calendar with the picked day's schedule, the size of Home.
    calendar: { width: WIDTH, height: HEIGHT + HOME_GROW, margin: 44 },
    // the widget strip (owner, 2026-12-24): one row of 150-high cards; its width follows the cards
    // (notchwidgets.js layout(), handed in as `widgetsWidth`)
    // `margin`: rosa's page margins (22 a side) stay the same at every scale; only the cards scale, so
    // a smaller island never cuts the cards' tops (owner, 2026-12-24: "the tops are flat")
    widgets: { width: 1000, height: 194, margin: 44 }
};

function normView(v) {
    return VIEWS[v] ? v : "home";
}

// The views already redesigned in the island's one design (the Widget Strip's, docs/ISLAND-TODO.md): rosa's
// dashboard turns grey with smaller corners behind them. Each card joins as it is redesigned.
var LIFT_VIEWS = ["widgets", "home", "stats", "calendar"];
function liftView(v) {
    return LIFT_VIEWS.indexOf(v) >= 0;
}

// A card's size at `scale` (1 by default; scaleFor() gives the owner's setting).
function viewSize(v, scale, widgetsWidth) {
    var b = VIEWS[normView(v)], k = scale > 0 ? scale : 1;
    var w = normView(v) === "widgets" && widgetsWidth > 0 ? widgetsWidth : b.width;
    var m = b.margin || 0;
    return { width: Math.round((w - m) * k + m), height: Math.round((b.height - m) * k + m) };
}

// ---- Size from Settings > Island > Dashboard width (owner, 2026-12-23) ----------------------------
// The slider (600..1400 px, rosa's shelfWidth) sizes the whole dashboard: everything is drawn at this
// scale, so the layout keeps its shape. Rosa's default (1140) keeps the approved 800x368; the ends of
// the slider give 0.75 and 1.25.
var SIZE_DEFAULT = 1140, SIZE_MIN = 600, SIZE_MAX = 1400;
function scaleFor(shelfWidth) {
    var w = Number(shelfWidth);
    if (!isFinite(w) || shelfWidth === undefined || shelfWidth === null || shelfWidth === "") return 1;
    w = Math.max(SIZE_MIN, Math.min(SIZE_MAX, w));
    var k = w <= SIZE_DEFAULT ? 0.75 + 0.25 * (w - SIZE_MIN) / (SIZE_DEFAULT - SIZE_MIN)
                              : 1 + 0.25 * (w - SIZE_DEFAULT) / (SIZE_MAX - SIZE_DEFAULT);
    return Math.round(k * 1000) / 1000;
}

// "4.9 / 15 GB" from bytes used and total.
function memLabel(usedBytes, totalBytes) {
    var gb = 1073741824;
    var u = Number(usedBytes) / gb, t = Number(totalBytes) / gb;
    if (!isFinite(u) || !isFinite(t) || t <= 0) return "--";
    return u.toFixed(1) + " / " + Math.round(t) + " GB";
}

function pctLabel(fraction) {
    var f = Number(fraction);
    if (!isFinite(f)) return "--";
    return Math.round(Math.max(0, Math.min(1, f)) * 100) + "%";
}

// A sparkline's points in a w x h box from values 0..1 (oldest first): "x,y x,y ...". Empty with fewer
// than two values.
function sparkPoints(values, w, h) {
    var v = (values || []).filter(function (x) { return isFinite(Number(x)); });
    if (v.length < 2) return [];
    var out = [];
    for (var i = 0; i < v.length; i++) {
        var f = Math.max(0, Math.min(1, Number(v[i])));
        out.push({ x: i * w / (v.length - 1), y: h - f * h });
    }
    return out;
}

// ---- The left pill follows the card (owner, 2026-12-23) -------------------------------------------
// What the tab row's named pill shows for each card. Home is always in the row (its house icon); on any
// other card a second pill names that card, and the house takes the island back Home.
var VIEW_META = {
    home: { icon: "home", name: "Home" },
    stats: { icon: "stats", name: "Stats" },
    calendar: { icon: "calendar", name: "Calendar" },
    widgets: { icon: "home", name: "Widgets" },
    wifi: { icon: "wifi", name: "Wi-Fi" },
    bluetooth: { icon: "bluetooth", name: "Bluetooth" },
    sound: { icon: "sound", name: "Sound" }
};

// { icon, name } of the card shown (Home for anything unknown).
function viewMeta(v) {
    return Object.prototype.hasOwnProperty.call(VIEW_META, v) ? VIEW_META[v] : VIEW_META.home;
}

// A right-hand button that opens a card instead of an action: its card's view name, or "".
function cardFor(id) {
    return Object.prototype.hasOwnProperty.call(VIEWS, id) && id !== "home" ? id : "";
}

// ---- The Home button takes the tapped card button's place (owner, 2026-12-23) --------------------
// On Home there is no Home button. Tap a card button (Stats; Wi-Fi, Bluetooth, Sound once their cards
// exist) and the island goes to that card while the same button turns into Home (and stays out after
// the other buttons tuck in, so the way back is always there). Tap it to go back Home.
function slotIcon(id, view) {
    return cardFor(id) && view === id ? "home" : id;
}

// Where a tap on the slot goes: a view name, or "" for an action button (Settings, DND, Lock...).
function slotTarget(id, view) {
    if (!cardFor(id)) return "";
    return view === id ? "home" : id;
}

// The slot that is the way back Home stays out whatever the reveal does.
function slotStaysOut(id, view) {
    return !!cardFor(id) && view === id;
}

// ---- Polish: tap a calendar day to see its events in Up Next (owner, 2026-12-23) ------------------
var MONTH_SHORT = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"];

// The events on one "YYYY-MM-DD" day (multi-day events count on each of their days): all-day ones
// first, then by start time, at most `max` (3 by default). Each is { title, when, link, colour }, like
// upNext, with `when` the time alone ("All day", "9:30 AM").
function dayEvents(events, iso, max) {
    var limit = max || 3;
    var list = [];
    var src = events || [];
    for (var i = 0; i < src.length; i++) {
        var e = src[i];
        if (!e || !e.date) continue;
        var last = e.endDate && e.endDate.length > 0 ? e.endDate : e.date;
        if (e.date <= iso && iso <= last) list.push(e);
    }
    list.sort(function (a, b) { return minutesOf(a.time) - minutesOf(b.time); });
    var out = [];
    for (var j = 0; j < list.length && out.length < limit; j++) {
        var ev = list[j], start = minutesOf(ev.time);
        out.push({ id: ev.id, title: eventTitle(ev.text), when: start < 0 ? "All day" : clock12(start), link: meetingLink(ev.text),
                   colour: ev.colour || EVENT_COLOURS[out.length % EVENT_COLOURS.length] });
    }
    return out;
}

// The Up Next heading for a picked day: "Today", "Tomorrow", "Yesterday" or "Sat, Dec 26".
function dayTitle(iso, todayIso) {
    var d = dayDiff(todayIso, iso);
    if (d === 0) return "Today";
    if (d === 1) return "Tomorrow";
    if (d === -1) return "Yesterday";
    var p = iso.split("-");
    var date = new Date(+p[0], +p[1] - 1, +p[2]);
    return WEEKDAY_SHORT[date.getDay()] + ", " + MONTH_SHORT[date.getMonth()] + " " + date.getDate();
}

// The day picked after a tap on `iso`: tapping the picked day again, or today, goes back to Up Next ("").
function pickDay(picked, iso, todayIso) {
    return iso === picked || iso === todayIso ? "" : iso;
}

// ---- The weather place, set from the dashboard (owner, 2026-12-23) ---------------------------------
// Automatic places come from the internet connection and can be far off on mobile data, so the place
// line says so, and a tap on it lets the owner type the real one (saved as Flags.islandWeatherPlace).

// What was typed, tidied: trimmed, single spaces, at most 80 characters. "" means automatic.
function cleanPlace(text) {
    return String(text === undefined || text === null ? "" : text).replace(/\s+/g, " ").trim().slice(0, 80);
}

// The place shown in the weather line: the found city, "(auto)" when it was guessed; a typed place
// with no city name (coordinates) shows as typed.
function cityLabel(city, typed) {
    var c = String(city || "");
    if (!typed) return c ? c + " (auto)" : "";
    return c || String(typed);
}

// ---- C1: the Calendar card's schedule (owner, 2026-12-23) -----------------------------------------
// Every event on one "YYYY-MM-DD" day, all-day first, then by start: { id, title, range, link, colour }
// with range "All day", "8:15 AM" or "10:00 AM – 10:30 AM".
function daySchedule(events, iso) {
    var all = dayEvents(events, iso, 1000);
    var src = events || [];
    var byKey = {};
    // The entry for this day (a repeating event has one per date, all with the same id).
    for (var i = 0; i < src.length; i++) {
        var x = src[i];
        if (!x || !x.date) continue;
        var last = x.endDate && x.endDate.length > 0 ? x.endDate : x.date;
        if (x.date <= iso && iso <= last) byKey[x.id] = x;
    }
    return all.map(function (e) {
        var ev = byKey[e.id] || {};
        var start = minutesOf(ev.time), end = minutesOf(ev.endTime);
        var range = start < 0 ? "All day" : end >= 0 ? clock12(start) + " – " + clock12(end) : clock12(start);
        return { id: e.id, title: e.title, range: range, link: e.link, colour: e.colour,
                 // C4: what the edit form needs
                 date: ev.date || iso, time: ev.time || "", endTime: ev.endTime || "",
                 remind: typeof ev.remind === "number" ? ev.remind : -1,
                 calendarUid: ev.calendarUid || "", uid: ev.uid || "", editable: canEdit(ev),
                 repeat: ev.repeat || "" };
    });
}

// ---- C2/C4: the add / edit form (owner, 2026-12-23) -----------------------------------------------
// A typed time -> "HH:MM", or "" when it is not one: "9", "930", "9:30", "9.30", "21:05", "9pm", "9:30 PM".
function parseTime(text) {
    var t = String(text === undefined || text === null ? "" : text).trim().toLowerCase().replace(/\s+/g, "");
    var m = /^(\d{1,2})(?:[:.](\d{2}))?(am|pm)?$/.exec(t) || /^(\d{1,2})(\d{2})(am|pm)?$/.exec(t);
    if (!m) return "";
    var h = Number(m[1]), mi = Number(m[2] || 0), ap = m[3];
    if (mi > 59) return "";
    if (ap) {
        if (h < 1 || h > 12) return "";
        h = (h % 12) + (ap === "pm" ? 12 : 0);
    } else if (h > 23) return "";
    return pad2(h) + ":" + pad2(mi);
}

// Reminder choices, in minutes before the start (-1 = none), and their labels.
var REMIND_CHOICES = [-1, 0, 5, 15, 30, 60];
function remindLabel(m) {
    if (m < 0) return "None";
    if (m === 0) return "At time";
    if (m % 1440 === 0) return (m / 1440) + (m === 1440 ? " day" : " days");
    if (m % 60 === 0) return (m / 60) + (m === 60 ? " hour" : " hours");
    return m + " min";
}

// What is missing in the form, in plain words, or "" when it can be saved.
function formError(f) {
    if (!String(f.title || "").trim()) return "Add a title";
    if (!f.allDay) {
        if (!String(f.time || "").trim()) return "Add a start time";
        if (!parseTime(f.time)) return "Start time? (like 9:30 or 2pm)";
        if (String(f.endTime || "").trim() && !parseTime(f.endTime)) return "End time? (like 10:30 or 3pm)";
    }
    return "";
}

// The island's own events can always be changed; synced ones when their calendar takes writes and the
// event does not repeat (changing one would change every time it repeats).
function canEdit(e) {
    if (!e || !e.calendarUid) return true;
    return e.writable === true && e.recurring !== true;
}

// An edited title keeps the event's meeting link (the island keeps the link in its own events' text).
function withLink(title, link) {
    var t = String(title || "").trim();
    return link && t.indexOf(link) < 0 ? t + " " + link : t;
}

// ---- Weather on the Calendar card (owner, 2026-12-23: calendar and weather together) --------------
// The weather service's forecast (7 days: { date, code, tempMax, tempMin }) for one day -> { code, hi, lo },
// or null when that day has none.
function dayWeather(forecast, iso) {
    var f = forecast || [];
    for (var i = 0; i < f.length; i++) {
        var d = f[i];
        if (d && d.date === iso && isFinite(Number(d.code)) && d.code !== undefined)
            return { code: Number(d.code), hi: Math.round(Number(d.tempMax)), lo: Math.round(Number(d.tempMin)) };
    }
    return null;
}

// { "YYYY-MM-DD": code } for every forecast day (the small pictures in the month grid).
function forecastMap(forecast) {
    var m = {};
    var f = forecast || [];
    for (var i = 0; i < f.length; i++) if (f[i] && f[i].date && f[i].code !== undefined) m[f[i].date] = Number(f[i].code);
    return m;
}

// "31° / 16° · Clear sky" (the condition left out when unknown); "" without a forecast.
function dayWeatherLine(w, condition) {
    if (!w) return "";
    return w.hi + "° / " + w.lo + "°" + (condition ? " · " + condition : "");
}

// The big number on the Calendar card's weather: today, the temperature now (as on Home); any other day,
// its high. "" without a forecast.
function dayTemp(w, isToday, currentC, available) {
    if (!w) return "";
    return (isToday && available ? Math.round(Number(currentC) || 0) : w.hi) + "°";
}

// What the Calendar card draws for a day: { code, isDay, condition }. Today uses the same reading as Home
// (the weather now: code, day or night, description), so the two never disagree; other days their
// forecast (daytime picture). null without a forecast. `cond(code)` names a code.
function dayLook(w, isToday, now, cond) {
    if (!w) return null;
    if (isToday && now && now.available)
        return { code: Number(now.weatherCode), isDay: now.isDay !== false, condition: String(now.description || "") };
    return { code: w.code, isDay: true, condition: cond ? String(cond(w.code) || "") : "" };
}

// ---- The day tile on the Calendar card (owner's reference, 2026-12-23) -----------------------------
var WEEKDAY_NAMES = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"];

// "YYYY-MM-DD" -> { month: "October", year: "2026", day: "12", weekday: "Monday" }, or null.
function dayTile(iso) {
    var m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(String(iso || ""));
    if (!m) return null;
    var d = new Date(+m[1], +m[2] - 1, +m[3]);
    if (d.getMonth() !== +m[2] - 1) return null;
    return { month: MONTHS[d.getMonth()], year: m[1], day: String(d.getDate()), weekday: WEEKDAY_NAMES[d.getDay()] };
}

// ---- The Calendar's month card: four looks the owner switches between (2026-12-25) ------------------
// "clean" (a Monday-first month with week numbers), "busy" (each day filled by how many events it has),
// "weeks" (the month as weeks, one open with its days) and "agenda" (the next days as a timeline).
// The choice is Flags.islandCalendarLook; the look button on the card steps to the next.
var CAL_LOOKS = ["clean", "busy", "weeks", "agenda"];
var CAL_LOOK_NAMES = { clean: "Month", busy: "Busy", weeks: "Weeks", agenda: "Agenda" };
function normLook(l) {
    return CAL_LOOKS.indexOf(l) >= 0 ? l : "clean";
}
function nextLook(l) {
    return CAL_LOOKS[(CAL_LOOKS.indexOf(normLook(l)) + 1) % CAL_LOOKS.length];
}

// ISO week number (weeks start on Monday; week 1 holds the year's first Thursday).
function isoWeek(year, month, day) {
    var d = new Date(Date.UTC(year, month, day));
    var dow = d.getUTCDay() || 7;
    d.setUTCDate(d.getUTCDate() + 4 - dow);
    var y0 = new Date(Date.UTC(d.getUTCFullYear(), 0, 1));
    return Math.ceil(((d - y0) / 86400000 + 1) / 7);
}

function isoOf(d) {
    return d.getFullYear() + "-" + pad2(d.getMonth() + 1) + "-" + pad2(d.getDate());
}

// Six Monday-first weeks covering the month: [{ week, days: [{ day, iso, inMonth, isToday, weekend }] }].
function mondayRows(year, month, todayIso) {
    var first = new Date(year, month, 1);
    var lead = (first.getDay() + 6) % 7;            // days before the 1st, counting from Monday
    var rows = [];
    for (var r = 0; r < 6; r++) {
        var days = [];
        for (var c = 0; c < 7; c++) {
            var d = new Date(year, month, 1 - lead + r * 7 + c);
            var iso = isoOf(d);
            days.push({ day: d.getDate(), iso: iso, inMonth: d.getMonth() === ((month % 12) + 12) % 12,
                        isToday: iso === todayIso, weekend: c >= 5 });
        }
        var m = new Date(year, month, 1 - lead + r * 7);
        rows.push({ week: isoWeek(m.getFullYear(), m.getMonth(), m.getDate()), days: days });
    }
    return rows;
}

// How many events fall on each day of `isos` (an event spanning days counts on each): { iso: n }.
function dayCounts(events, isos) {
    var out = {};
    for (var i = 0; i < isos.length; i++) out[isos[i]] = 0;
    (events || []).forEach(function (e) {
        if (!e || !e.date) return;
        var last = e.endDate && e.endDate.length > 0 ? e.endDate : e.date;
        for (var j = 0; j < isos.length; j++)
            if (e.date <= isos[j] && isos[j] <= last) out[isos[j]]++;
    });
    return out;
}

// How strongly a busy-look day is filled: 0 free, 1 one event, 2 two, 3 three or more.
function busyLevel(n) {
    var v = Number(n) || 0;
    return v <= 0 ? 0 : v >= 3 ? 3 : v;
}

// The weeks of the month for the weeks look: [{ week, label ("Dec 28 – Jan 3"), count, isThis, days }].
// `counts` from dayCounts over the rows' days. Weeks wholly in the next month are left out.
function monthWeeks(rows, counts) {
    var out = [];
    for (var r = 0; r < rows.length; r++) {
        var d = rows[r].days;
        if (!d.some(function (x) { return x.inMonth; })) continue;
        var a = d[0].iso.split("-"), b = d[6].iso.split("-");
        var label = MONTH_SHORT[+a[1] - 1] + " " + (+a[2]) + " – " + (a[1] === b[1] ? "" : MONTH_SHORT[+b[1] - 1] + " ") + (+b[2]);
        var n = 0, now = false;
        for (var c = 0; c < 7; c++) { n += counts[d[c].iso] || 0; if (d[c].isToday) now = true; }
        out.push({ week: rows[r].week, label: label, count: n, isThis: now, days: d });
    }
    return out;
}

// Which week is open in the weeks look: the one holding the picked day, else today, else the first.
function openWeek(weeks, pickedIso, todayIso) {
    var want = pickedIso || todayIso;
    for (var i = 0; i < weeks.length; i++)
        if (weeks[i].days.some(function (x) { return x.iso === want; })) return i;
    return 0;
}

var DOW_SHORT = ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"];

// The agenda look: `n` days from `fromIso`, each { iso, dow, day, isToday, items } (items as dayEvents).
function agendaDays(events, fromIso, todayIso, n) {
    var p = fromIso.split("-"), out = [];
    for (var i = 0; i < (n || 7); i++) {
        var d = new Date(+p[0], +p[1] - 1, +p[2] + i);
        var iso = isoOf(d);
        out.push({ iso: iso, dow: DOW_SHORT[d.getDay()], day: d.getDate(), isToday: iso === todayIso,
                   items: dayEvents(events, iso, 3) });
    }
    return out;
}
