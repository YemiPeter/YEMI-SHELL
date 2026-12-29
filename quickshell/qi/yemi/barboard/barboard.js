.pragma library
.import "../notchhome/notchhome.js" as NH
.import "../notchnotif/notchnotif.js" as N
// YEMI-Shell: the rules of the board under the bar's date (owner, 2026-12-29; docs/BAR.md, step 6: "Calendar at the top, the notification
// stacks at the bottom"): the big date beside a small month, the picked day's events, and where each card of the stacks stands.
// Tests: tests/js/barboard.test.js.

var WIDTH = 372, PAD = 14, RADIUS = 28;
var INNER = WIDTH - 2 * PAD;
var TALL = 760;                     // never higher than this; the stacks scroll

// ── the calendar ───────────────────────────────────────────────────
var CELL = 30, LETTERS = 20, SIDE = 100, BODY = 170;       // a day, the row of letters, the big date's column; the least it needs in height
var EVENT = 32, EVENTS = 114;                              // an event; more than three scroll, the fourth looks out
// The day that is picked decides the month, so the big date, the month's name and the days always belong together.
function monthOf(iso) { return { year: +iso.slice(0, 4), month: +iso.slice(5, 7) - 1 }; }
// The days of its month, whole weeks from Monday; as many weeks as it has.
function days(iso, todayIso) {
    var m = monthOf(iso), out = [];
    NH.mondayRows(m.year, m.month, todayIso).forEach(function (r) { if (r.days.some(function (d) { return d.inMonth; })) out = out.concat(r.days); });
    return out;
}
// Another month: its first day, or today in this one.
function turn(iso, todayIso, by) {
    var m = monthOf(iso), to = NH.shiftMonth(m.year, m.month, by), first = NH.isoDate(to.year, to.month, 1);
    return first.slice(0, 7) === todayIso.slice(0, 7) ? todayIso : first;
}
function shortMonth(iso) { return NH.MONTH_SHORT[monthOf(iso).month]; }
function dateOf(iso) { var m = monthOf(iso); return new Date(m.year, m.month, +iso.slice(8, 10)); }
function weekday(iso) { return NH.WEEKDAY_NAMES[dateOf(iso).getDay()]; }
function longDay(iso) { return weekday(iso) + " " + (+iso.slice(8, 10)) + " " + NH.MONTHS[monthOf(iso).month]; }
// "Today, Monday 28 December", and how many events when they do not all show.
function dayLine(iso, todayIso, n) {
    var off = Math.round((Date.UTC(+iso.slice(0, 4), +iso.slice(5, 7) - 1, +iso.slice(8, 10)) - Date.UTC(+todayIso.slice(0, 4), +todayIso.slice(5, 7) - 1, +todayIso.slice(8, 10))) / 86400000);
    var near = { "0": "Today, ", "1": "Tomorrow, ", "-1": "Yesterday, " }[off] || "";
    return near + longDay(iso) + (n > 3 ? ", " + n + " events" : "");
}
function two(n) { return n < 10 ? "0" + n : "" + n; }
// The day's events, all-day ones first, in the bar's 24 hours: { title, when, colour }
function events(list, iso) {
    return NH.daySchedule(list, iso).map(function (e) {
        var m = NH.minutesOf(e.time);
        return { title: e.title, when: m < 0 ? "All day" : two(Math.floor(m / 60)) + ":" + two(m % 60), colour: e.colour };
    });
}
// The colours of a day's dots, three at most, for every day of `isos`.
function dots(list, isos) {
    var out = {};
    isos.forEach(function (iso) { out[iso] = NH.dayEvents(list, iso, 3).map(function (e) { return e.colour; }); });
    return out;
}
function dayWords(iso, n) { return longDay(iso) + (n ? ", " + n + (n > 1 ? " events" : " event") : ""); }
function bodyHeight(count) { return Math.max(BODY, LETTERS + count / 7 * CELL); }
function eventsHeight(n) { return Math.min(EVENTS, Math.max(1, n) * EVENT); }
function cardHeight(count, n) { return 12 + bodyHeight(count) + 8 + 16 + 4 + eventsHeight(n) + 8; }

// ── the notifications ──────────────────────────────────────────────
var HEAD = 52, HEAD_ROW = 30;       // "Notifications, Clear all" with the room around it
var FOLD = 76, LIVE = 119, LINE = 17;       // a card in a stack; one of a spread stack, and a second line of words
var PEEK = 8, BEHIND = 2;           // how far a card looks out below the one before it, and how many do
var GAP = 10, NEAR = 8, NAME = 36;  // between two stacks, two cards of one, and the line above a spread one
var NONE = 132;                     // "No notifications"
var END = PAD - GAP;                // below the last one
var LEAVE_MS = 450;

// The service's groups as stacks: the app that spoke last on top, its newest card in front. A card's key is its number: it stays the
// same when its sender changes it, or closes it (the service then keeps a copy in its place). `hidden`: Settings hides what they say; then only the app shows.
function stacks(appGroups, systemGroups, received, hidden) {
    var used = {};
    return N.apps(appGroups, systemGroups, received).map(function (g) {
        var cards = g.items.map(function (n, i) {
            var at = Number(received(n)) || 0, key = String(n.id || 0);
            while (used[key]) key += "+";
            used[key] = true;
            var chat = !hidden && !!n.hasInlineReply;
            return { key: key, app: g.app, order: i, at: at, n: n, title: !hidden && N.plain(n.summary) || g.app, body: hidden ? "" : N.plain(n.body), chat: chat,
                     hint: chat && n.inlineReplyPlaceholder || "Reply…", acts: hidden || chat ? [] : N.buttons(n.actions).slice(0, 2) };
        });
        cards.sort(function (a, b) { return b.at - a.at || a.order - b.order; });
        return { app: g.app, cards: cards };
    });
}
function total(list) { return list.reduce(function (n, s) { return n + s.cards.length; }, 0); }
// Where everything stands: { at: { key: { y, h, k, live, count } }, name: { app, y } or null, height }. k: how deep in its folded stack.
// lines(card): how many lines its words need, 1 or 2.
function arrange(list, spread, lines) {
    var y = 0, at = {}, name = null;
    list.forEach(function (s) {
        var n = s.cards.length;
        if (s.app === spread) {
            name = { app: s.app, y: y }; y += NAME;
            s.cards.forEach(function (c) { var h = LIVE + (lines(c) > 1 ? LINE : 0); at[c.key] = { y: y, h: h, k: 0, live: true, count: n }; y += h + NEAR; });
            y += GAP - NEAR;
        } else {
            s.cards.forEach(function (c, i) { at[c.key] = { y: y + Math.min(i, BEHIND) * PEEK, h: FOLD, k: i, live: false, count: n }; });
            y += FOLD + Math.min(n - 1, BEHIND) * PEEK + GAP;
        }
    });
    return { at: at, name: name, height: list.length ? y + END : NONE + PAD };
}
// The cards that have to be there at all: of a folded stack the front one and the two that look out.
function needed(list, spread) {
    var out = [];
    list.forEach(function (s) { (s.app === spread ? s.cards : s.cards.slice(0, BEHIND + 1)).forEach(function (c) { out.push(c.key); }); });
    return out;
}
// How high the part that scrolls is, on a screen with `free` px below the bar.
function view(height, calendar, free) { return Math.max(FOLD + GAP, Math.min(height, Math.min(TALL, free) - PAD - calendar - HEAD)); }
// Where it scrolls to when a stack spreads: its name at the top, as far as there is something below it.
function scrollTo(y, height, viewed) { return Math.max(0, Math.min(y, height - viewed)); }
function cardWords(c, count) { return c.app + ", " + (count > 1 ? count + " notifications" : "1 notification") + ": " + c.title; }
