// Rosa's island dashboard in the NotchBar design (docs/ISLAND-DASHBOARD.md). Pure logic, tested in
// tests/js/notchhome.test.js.
.pragma library

// The open Home page at uiScale 1 (the NotchBar reference: about 46% of the screen wide and 41% tall;
// this is that on 1920x1080, a little shorter).
var WIDTH = 860;
var HEIGHT = 400;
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
// tuck back in the reverse order.
var HIDDEN = ["settings", "stats"];
// How long the cursor may be away before they tuck back in, and the time between two buttons.
var HIDE_DELAY = 600;
var STAGGER = 90;

// Shown when the arrow pinned them open, or while the cursor is near.
function revealed(pinned, near) {
    return !!pinned || !!near;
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
