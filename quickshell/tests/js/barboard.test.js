// The rules of the board under the bar's date: the calendar and the notification stacks (qi/yemi/barboard/barboard.js; docs/BAR.md, step 6).
const test = require("node:test"), assert = require("node:assert"), path = require("node:path");
const { load } = require("./load.js");
const B = load("barboard.js", path.resolve(__dirname, "../../qi/yemi/barboard"));
const j = x => JSON.parse(JSON.stringify(x));
const T = "2026-12-28";

test("the picked day's month: whole weeks from Monday, as many as it has", () => {
    const d = B.days(T, T);
    assert.equal(d.length, 35); assert.equal(d[0].iso, "2026-11-30"); assert.equal(d[34].iso, "2027-01-03");
    assert.deepEqual(j(d.filter(x => x.isToday).map(x => x.iso)), [T]); assert.equal(d[0].inMonth, false); assert.equal(d[1].inMonth, true);
    assert.equal(B.days("2027-02-10", T).length, 28);      // four weeks exactly
    assert.equal(B.days("2027-05-01", T).length, 42);      // six
});
test("another month picks its first day, this month today; also over a year's end and from the 31st", () => {
    assert.equal(B.turn(T, T, 1), "2027-01-01"); assert.equal(B.turn("2027-01-01", T, -1), T); assert.equal(B.turn("2027-01-31", T, 1), "2027-02-01");
    assert.equal(B.turn("2026-01-15", T, -1), "2025-12-01"); assert.equal(B.turn("2026-12-03", T, -1), "2026-11-01");
});
test("what stands above the day's events", () => {
    assert.equal(B.dayLine(T, T, 2), "Today, Monday 28 December"); assert.equal(B.dayLine("2026-12-29", T, 0), "Tomorrow, Tuesday 29 December");
    assert.equal(B.dayLine("2026-12-27", T, 3), "Yesterday, Sunday 27 December"); assert.equal(B.dayLine("2026-12-18", T, 4), "Friday 18 December, 4 events");
    assert.equal(B.dayLine("2027-12-28", T, 0), "Tuesday 28 December");
    assert.equal(B.weekday(T), "Monday"); assert.equal(B.shortMonth(T), "Dec");
    assert.equal(B.dayWords(T, 0), "Monday 28 December"); assert.equal(B.dayWords(T, 1), "Monday 28 December, 1 event"); assert.equal(B.dayWords(T, 2), "Monday 28 December, 2 events");
});
const EV = [{ id: 1, date: T, time: "18:05", text: "Gym", colour: "#0f0" }, { id: 2, date: T, time: "9:30", text: "Call", colour: "#00f" }, { id: 3, date: "2026-12-27", endDate: "2026-12-29", time: "", text: "Trip", colour: "#f00" },
            { id: 4, date: T, time: "20:00", text: "Film", colour: "#ff0" }];
test("a day's events in 24 hours, all-day ones first; a dot for each, three at most", () => {
    assert.deepEqual(j(B.events(EV, T)).map(e => [e.title, e.when, e.colour]), [["Trip", "All day", "#f00"], ["Call", "09:30", "#00f"], ["Gym", "18:05", "#0f0"], ["Film", "20:00", "#ff0"]]);
    assert.deepEqual(j(B.dots(EV, [T, "2026-12-29", "2026-12-30"])), { [T]: ["#f00", "#00f", "#0f0"], "2026-12-29": ["#f00"], "2026-12-30": [] });
    assert.deepEqual(j(B.events([], T)), []);
});
test("the calendar's height: the arrows never move; more than three events scroll", () => {
    assert.equal(B.bodyHeight(28), 170); assert.equal(B.bodyHeight(35), 170); assert.equal(B.bodyHeight(42), 200);
    assert.equal(B.eventsHeight(0), 32); assert.equal(B.eventsHeight(3), 96); assert.equal(B.eventsHeight(9), 114);
});

const note = (id, app, at, more) => Object.assign({ id, appName: app, summary: "S" + id, body: "B" + id, at, actions: [], hasInlineReply: false }, more);
const got = n => n.at;
const groups = (...l) => { const by = {}; for (const n of l) (by[n.appName] = by[n.appName] || []).push(n); return Object.keys(by).map(appName => ({ appName, items: by[appName] })) };
const some = () => B.stacks(groups(note(1, "Chat", 10, { hasInlineReply: true }), note(2, "Mail", 20), note(3, "Chat", 30), note(4, "Chat", 25), note(5, "Chat", 5)), [], got, false);
test("a stack for each app, the one that spoke last on top, its newest card in front", () => {
    const s = some();
    assert.deepEqual(j(s.map(x => [x.app, x.cards.map(c => c.n.id)])), [["Chat", [3, 4, 1, 5]], ["Mail", [2]]]); assert.equal(B.total(s), 5); assert.equal(B.total([]), 0);
});
test("a card keeps its key when its sender closes it, and no two have the same", () => {
    const a = note(7, "Chat", 70), copy = note(7, "Chat", 70, { hasInlineReply: false });
    assert.equal(B.stacks(groups(a), [], got)[0].cards[0].key, B.stacks(groups(copy), [], got)[0].cards[0].key);
    const s = B.stacks(groups(note(0, "A", 5), note(0, "A", 5), note(0, "B", 5)), [], got); const keys = s.flatMap(x => x.cards.map(c => c.key));
    assert.equal(new Set(keys).size, 3);
});
test("what a card offers: a chat its reply, others two of their own buttons; hidden in Settings, only the app's name", () => {
    const acts = ["default", "a", "b", "c"].map(i => ({ identifier: i, text: i })), all = groups(note(1, "Mail", 1, { actions: acts, body: "<b>Hi</b> &amp; bye" }), note(2, "Chat", 2, { hasInlineReply: true, inlineReplyPlaceholder: "To Ada", actions: acts }));
    const [chat, mail] = B.stacks(all, [], got, false).map(s => s.cards[0]);
    assert.deepEqual(j([mail.chat, mail.acts.map(a => a.identifier), mail.body]), [false, ["a", "b"], "Hi & bye"]); assert.deepEqual(j([chat.chat, chat.hint, chat.acts]), [true, "To Ada", []]);
    const [c2, m2] = B.stacks(all, [], got, true).map(s => s.cards[0]);
    assert.deepEqual(j([m2.title, m2.body, m2.acts, c2.title, c2.chat]), ["Mail", "", [], "Chat", false]);
    assert.equal(B.stacks(groups(note(9, "Mail", 1, { summary: "" })), [], got)[0].cards[0].title, "Mail");
});
test("folded: two look out below the front one, the rest are behind them", () => {
    const s = some(), a = B.arrange(s, "", () => 1), k = s[0].cards.map(c => a.at[c.key]);
    assert.deepEqual(j(k.map(p => [p.y, p.h, p.k, p.live, p.count])), [[0, 76, 0, false, 4], [8, 76, 1, false, 4], [16, 76, 2, false, 4], [16, 76, 3, false, 4]]);
    assert.equal(a.at[s[1].cards[0].key].y, 76 + 16 + 10); assert.equal(a.height, 102 + 76 + 14); assert.equal(a.name, null);
    assert.deepEqual(j(B.needed(s, "").length), 4);
});
test("spread: its name, then every card below the one before; the others go down", () => {
    const s = some(), a = B.arrange(s, "Chat", c => c.n.id === 4 ? 2 : 1), k = s[0].cards.map(c => a.at[c.key]);
    assert.deepEqual(j(a.name), { app: "Chat", y: 0 }); assert.deepEqual(j(k.map(p => [p.y, p.h, p.live])), [[36, 119, true], [163, 136, true], [307, 119, true], [434, 119, true]]);
    assert.equal(a.at[s[1].cards[0].key].y, 434 + 119 + 10); assert.equal(a.at[s[1].cards[0].key].live, false); assert.equal(B.needed(s, "Chat").length, 5);
});
test("nothing: room for its words", () => assert.equal(B.arrange([], "", () => 1).height, 132 + 14));
test("never higher than it may be; only the stacks give way, and one card always shows", () => {
    assert.equal(B.view(200, 300, 1000), 200); assert.equal(B.view(2000, 300, 1000), 760 - 14 - 300 - 52); assert.equal(B.view(2000, 300, 600), 600 - 14 - 300 - 52); assert.equal(B.view(2000, 400, 300), 86);
});
test("a stack that spreads comes to the top, as far as there is something below it", () => {
    assert.equal(B.scrollTo(100, 900, 300), 100); assert.equal(B.scrollTo(800, 900, 300), 600); assert.equal(B.scrollTo(100, 250, 300), 0);
});
test("to a screen reader", () => assert.equal(B.cardWords({ app: "Chat", title: "Ada" }, 3) + " / " + B.cardWords({ app: "Mail", title: "Report" }, 1), "Chat, 3 notifications: Ada / Mail, 1 notification: Report"));
