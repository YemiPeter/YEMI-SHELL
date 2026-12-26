.pragma library
// YEMI-Shell: the island's AI page (owner, 2026-12-26), in place of rosa's AI stats: Claude's usage (the 5-hour
// and weekly limits, from scripts/claude-usage-statusline.sh's file, like the Home card) and the owner's coding
// agents (Claude Code, OpenCode, Kilo, Goose, Amp; read by scripts/agent-sessions.py). Three looks, all built,
// one shown (Flags.islandAiLook; a Settings switch comes later):
//   sessions (A, the default): the Claude card + every agent's latest sessions
//   agents   (B): a Claude strip + one card per agent
//   today    (C): the Claude card + today's numbers + the latest sessions
// Above every look, a row of agent buttons (owner, 2026-12-26): All, then each agent found on the machine. Picking
// one shows only its sessions and numbers (Flags.islandAiAgent; "" = All); the Home Claude card opens it on Claude.
// Plain logic here so Node can test it (tests/js/notchai.test.js).

var LOOKS = ["sessions", "agents", "today"];
var LOOK_NAMES = { sessions: "Sessions", agents: "Agents", today: "Today" };
function normLook(v) { return LOOKS.indexOf(v) >= 0 ? v : "sessions"; }

var WIDTH = 800;
var HEIGHT = 336;      // 300 + the agent row
var CHIPS_H = 26, CHIPS_GAP = 10;
function size(scale) {
    var k = scale > 0 ? scale : 1;
    return { width: Math.round(WIDTH * k), height: Math.round(HEIGHT * k) };
}

var CLAUDE = "#d97757";
var TOOLS = {
    claude:   { name: "Claude Code", letter: "C", tint: ["#e8916f", "#c15f3c"] },
    opencode: { name: "OpenCode",    letter: "O", tint: ["#4dabf7", "#1864ab"] },
    kilo:     { name: "Kilo",        letter: "K", tint: ["#ffd43b", "#f08c00"] },
    goose:    { name: "Goose",       letter: "G", tint: ["#adb5bd", "#495057"] },
    amp:      { name: "Amp",         letter: "A", tint: ["#f783ac", "#c2255c"] },
    codex:    { name: "Codex",       letter: "X", tint: ["#e9ecef", "#495057"] },
    gemini:   { name: "Gemini",      letter: "Ge", tint: ["#91a7ff", "#7048e8"] }
};
function tool(key) { return TOOLS[key] || { name: String(key || "Agent"), letter: String(key || "?").charAt(0).toUpperCase(), tint: ["#868e96", "#495057"] }; }

var MIN = 60000, HOUR = 3600000, DAY = 86400000;
var RUNNING_MS = 10 * MIN;      // a session touched this recently, by an agent that is running, counts as running

// "1 h 12 min", "8 min", "2 d 3 h"
function span(ms) {
    var m = Math.max(0, Math.round(ms / MIN));
    if (m >= 1440) { var d = Math.floor(m / 1440), h = Math.floor(m % 1440 / 60); return d + " d" + (h ? " " + h + " h" : ""); }
    if (m >= 60) { var hh = Math.floor(m / 60), mm = m % 60; return hh + " h" + (mm ? " " + mm + " min" : ""); }
    return m + " min";
}
var DOW = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
function pad(n) { return n < 10 ? "0" + n : "" + n; }

// Claude's limits from the saved file: { session, sessionLine, week, weekLine, known }.
function usage(data, now) {
    var r = data && data.rate_limits;
    if (!r || !r.five_hour) return { session: 0, sessionLine: "No usage yet: run Claude Code", week: 0, weekLine: "", known: false };
    var five = r.five_hour, seven = r.seven_day || {};
    var fiveAt = (five.resets_at || 0) * 1000, sevenAt = (seven.resets_at || 0) * 1000;
    var fresh = fiveAt > 0 && fiveAt <= now;          // the window ended since the file was saved
    var weekFresh = sevenAt > 0 && sevenAt <= now;
    var wd = new Date(sevenAt);
    return {
        session: fresh ? 0 : Math.round(five.used_percentage || 0),
        sessionLine: fresh ? "A fresh 5-hour window" : (fiveAt ? "Resets in " + span(fiveAt - now) : ""),
        week: weekFresh ? 0 : Math.round(seven.used_percentage || 0),
        weekLine: weekFresh ? "A fresh week" : (sevenAt ? "Week resets " + DOW[wd.getDay()] + " " + pad(wd.getHours()) + ":" + pad(wd.getMinutes()) : ""),
        known: true
    };
}

// When a session was last active: "now", "12m", "3h", "yday", "Mon", "12 Dec".
function ago(ms, now) {
    var d = now - ms;
    if (!(ms > 0)) return "";
    if (d < 2 * MIN) return "now";
    if (d < HOUR) return Math.floor(d / MIN) + "m";
    var a = new Date(ms), b = new Date(now);
    var startToday = new Date(b.getFullYear(), b.getMonth(), b.getDate()).getTime();
    if (ms >= startToday) return Math.floor(d / HOUR) + "h";
    if (ms >= startToday - DAY) return "yday";
    if (ms >= startToday - 6 * DAY) return DOW[a.getDay()];
    return a.getDate() + " " + ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"][a.getMonth()];
}
function tokens(n) {
    var v = Math.max(0, +n || 0);
    if (v >= 1e6) return (v / 1e6).toFixed(v >= 1e7 ? 0 : 1) + "M";
    if (v >= 1e3) return Math.round(v / 1e3) + "k";
    return String(v);
}
function money(c) { return c === null || c === undefined || isNaN(+c) ? "" : "$" + (+c).toFixed(2); }

function runningCount(tools, key) {
    var n = 0;
    (tools || []).forEach(function (t) { if (!key || t.key === key) n += t.running || 0; });
    return n;
}
// Each session with `running`: its agent runs and it was touched lately (at most as many per agent as run).
function withRunning(sessions, tools, now) {
    var left = {};
    (tools || []).forEach(function (t) { left[t.key] = t.running || 0; });
    return (sessions || []).map(function (s) {
        var r = left[s.tool] > 0 && now - s.updated < RUNNING_MS;
        if (r) left[s.tool]--;
        var o = {}; for (var k in s) o[k] = s[k]; o.running = r;
        return o;
    });
}
function runningNames(tools) {
    return (tools || []).filter(function (t) { return t.running > 0; }).map(function (t) { return tool(t.key).name; }).join(", ");
}

// Today's numbers (sessions touched since midnight).
function today(sessions, now) {
    var b = new Date(now), start = new Date(b.getFullYear(), b.getMonth(), b.getDate()).getTime();
    var list = (sessions || []).filter(function (s) { return s.updated >= start; });
    var per = {}, tok = 0, cost = 0, paid = false;
    list.forEach(function (s) {
        tok += s.tokens || 0;
        if (s.cost !== null && s.cost !== undefined) { cost += +s.cost; paid = true; }
        per[s.tool] = (per[s.tool] || 0) + 1;
    });
    var busiest = "", most = 0;
    for (var k in per) if (per[k] > most) { most = per[k]; busiest = tool(k).name; }
    return { sessions: list.length, tokens: tok, cost: paid ? cost : null, busiest: busiest, tools: Object.keys(per).length };
}

// One card per installed agent, in the usual order: running count, latest session, tokens today.
function toolCards(tools, sessions, now) {
    var b = new Date(now), start = new Date(b.getFullYear(), b.getMonth(), b.getDate()).getTime();
    return (tools || []).filter(function (t) { return t.installed; }).map(function (t) {
        var mine = (sessions || []).filter(function (s) { return s.tool === t.key; });
        var tok = 0;
        mine.forEach(function (s) { if (s.updated >= start) tok += s.tokens || 0; });
        return { key: t.key, name: tool(t.key).name, running: t.running || 0, latest: mine.length ? mine[0] : null, tokensToday: tok };
    });
}

// ── the agent row ────────────────────────────────────────────────
// All, then every agent found on the machine, in the reader's order.
function chips(tools) {
    var out = [{ key: "", name: "All" }];
    (tools || []).forEach(function (t) { if (t.installed) out.push({ key: t.key, name: tool(t.key).name }); });
    return out;
}
// The saved pick, or All when that agent is not on the machine (any more).
function normAgent(key, tools) {
    if (!key) return "";
    return (tools || []).some(function (t) { return t.key === key && t.installed; }) ? key : "";
}
function forAgent(list, key) { return key ? (list || []).filter(function (s) { return s.tool === key; }) : (list || []); }
// The left card shows Claude's limits for All and for Claude; any other agent gets its own card.
function showsClaude(key) { return !key || key === "claude"; }
// One agent's card: running, sessions and tokens today, cost today, its latest session.
function agentCard(tools, sessions, key, now) {
    var t = (tools || []).filter(function (x) { return x.key === key; })[0] || { key: key, running: 0 };
    var mine = forAgent(sessions, key), d = today(mine, now);
    return { key: key, name: tool(key).name, running: t.running || 0, sessionsToday: d.sessions, tokensToday: d.tokens,
             cost: d.cost, latest: mine.length ? mine[0] : null, online: key === "amp" };
}
