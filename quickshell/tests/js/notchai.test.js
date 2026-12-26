// The island's AI page (qi/yemi/notchai/notchai.js; owner, 2026-12-26).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchai/notchai.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.A={LOOKS,normLook,size,tool,span,usage,ago,tokens,money,runningCount,withRunning,runningNames,today,toolCards};", C);
const A = C.A;
const J = v => JSON.parse(JSON.stringify(v));

const NOW = new Date(2026, 11, 26, 14, 0, 0).getTime();     // Sat 26 Dec 2026, 14:00
const MIN = 60000, HOUR = 3600000;

test("three looks, A (sessions) by default", () => {
    assert.deepStrictEqual(J(A.LOOKS), ["sessions", "agents", "today"]);
    assert.strictEqual(A.normLook(undefined), "sessions");
    assert.strictEqual(A.normLook("today"), "today");
    assert.deepStrictEqual(J(A.size(1)), { width: 800, height: 300 });
    assert.strictEqual(A.tool("kilo").letter, "K");
    assert.strictEqual(A.tool("codex").name, "codex");
});

test("Claude's limits", () => {
    const sec = ms => Math.floor(ms / 1000);
    const data = { rate_limits: { five_hour: { used_percentage: 95, resets_at: sec(NOW + 72 * MIN) },
                                  seven_day: { used_percentage: 35.4, resets_at: sec(new Date(2026, 11, 27, 9, 0).getTime()) } } };
    assert.deepStrictEqual(J(A.usage(data, NOW)), { session: 95, sessionLine: "Resets in 1 h 12 min", week: 35, weekLine: "Week resets Sun 09:00", known: true });
    const old = { rate_limits: { five_hour: { used_percentage: 95, resets_at: sec(NOW - MIN) }, seven_day: { used_percentage: 35, resets_at: sec(NOW - MIN) } } };
    const u = A.usage(old, NOW);
    assert.strictEqual(u.session, 0);
    assert.strictEqual(u.sessionLine, "A fresh 5-hour window");
    assert.strictEqual(u.week, 0);
    assert.strictEqual(A.usage(null, NOW).known, false);
    assert.strictEqual(A.span(8 * MIN), "8 min");
    assert.strictEqual(A.span(2 * HOUR), "2 h");
    assert.strictEqual(A.span(51 * HOUR), "2 d 3 h");
});

test("times, tokens and money", () => {
    assert.strictEqual(A.ago(NOW - 30000, NOW), "now");
    assert.strictEqual(A.ago(NOW - 12 * MIN, NOW), "12m");
    assert.strictEqual(A.ago(NOW - 3 * HOUR, NOW), "3h");
    assert.strictEqual(A.ago(NOW - 20 * HOUR, NOW), "yday");
    assert.strictEqual(A.ago(new Date(2026, 11, 22, 10).getTime(), NOW), "Tue");
    assert.strictEqual(A.ago(new Date(2026, 11, 12, 10).getTime(), NOW), "12 Dec");
    assert.strictEqual(A.ago(0, NOW), "");
    assert.strictEqual(A.tokens(950), "950");
    assert.strictEqual(A.tokens(182400), "182k");
    assert.strictEqual(A.tokens(1250000), "1.3M");
    assert.strictEqual(A.tokens(21912577), "22M");
    assert.strictEqual(A.money(1.844), "$1.84");
    assert.strictEqual(A.money(null), "");
});

const tools = [{ key: "claude", installed: true, running: 1 }, { key: "kilo", installed: true, running: 0 },
               { key: "opencode", installed: true, running: 0 }, { key: "amp", installed: false, running: 0 }];
const sessions = [
    { tool: "claude", title: "Island", updated: NOW - MIN, tokens: 1000, cost: null },
    { tool: "claude", title: "Older", updated: NOW - 3 * MIN, tokens: 500, cost: null },
    { tool: "kilo", title: "Wallpaper", updated: NOW - 2 * HOUR, tokens: 300, cost: 0.5 },
    { tool: "kilo", title: "Yesterday", updated: NOW - 20 * HOUR, tokens: 9999, cost: 9 }
];

test("running sessions: the agent runs and the session is fresh, one per running process", () => {
    const r = A.withRunning(sessions, tools, NOW).map(s => s.running);
    assert.deepStrictEqual(J(r), [true, false, false, false]);
    assert.strictEqual(A.runningCount(tools), 1);
    assert.strictEqual(A.runningCount(tools, "kilo"), 0);
    assert.strictEqual(A.runningNames(tools), "Claude Code");
});

test("today's numbers and one card per installed agent", () => {
    assert.deepStrictEqual(J(A.today(sessions, NOW)), { sessions: 3, tokens: 1800, cost: 0.5, busiest: "Claude Code", tools: 2 });
    assert.strictEqual(A.today([], NOW).cost, null);
    const cards = A.toolCards(tools, sessions, NOW);
    assert.deepStrictEqual(J(cards.map(c => c.key)), ["claude", "kilo", "opencode"]);   // Amp not installed
    assert.strictEqual(cards[0].latest.title, "Island");
    assert.strictEqual(cards[1].tokensToday, 300);
    assert.strictEqual(cards[2].latest, null);
});
