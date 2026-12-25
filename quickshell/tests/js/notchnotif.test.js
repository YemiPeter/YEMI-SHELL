// The island's Notifications page (qi/yemi/notchnotif/notchnotif.js; owner, 2026-12-25).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchnotif/notchnotif.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.N={LOOKS,look,WIDTH,HEIGHT,MARGIN,GAP,SIDE_W,MAIN_W,size,apps,total,pick,itemsOf,age,plain,initials,tint,buttons,swipeDismiss};", C);
const N = C.N;
const J = v => JSON.parse(JSON.stringify(v));

test("looks: apps (B) by default, stacks (C) to choose", () => {
    assert.strictEqual(N.look(undefined), "apps");
    assert.strictEqual(N.look("stacks"), "stacks");
    assert.strictEqual(N.look("nope"), "apps");
});

test("the two columns fill the island inside its margin", () => {
    assert.strictEqual(N.SIDE_W + N.GAP + N.MAIN_W, N.WIDTH - N.MARGIN);
    assert.deepStrictEqual(J(N.size(1)), { width: 800, height: 300 });
});

test("apps: one list, the app that spoke last first, empty groups dropped", () => {
    const t = { a1: 100, a2: 300, m1: 200, s1: 50 };
    const recv = n => t[n.id];
    const list = N.apps([{ appName: "Discord", items: [{ id: "a2" }, { id: "a1" }] }, { appName: "Mail", items: [{ id: "m1" }] }, { appName: "Empty", items: [] }],
                        [{ appName: "System", items: [{ id: "s1" }] }], recv);
    assert.deepStrictEqual(J(list.map(g => [g.app, g.count])), [["Discord", 2], ["Mail", 1], ["System", 1]]);
    assert.strictEqual(N.total(list), 4);
    assert.strictEqual(N.apps(null, null, recv).length, 0);
    const later = N.apps([{ appName: "Discord", items: [{ id: "a1" }] }, { appName: "Mail", items: [{ id: "m1" }] }], [], recv);
    assert.strictEqual(later[0].app, "Mail");
});

test("pick: the chosen app while it has notifications, else the newest", () => {
    const list = [{ app: "Discord", items: [1, 2] }, { app: "Mail", items: [3] }];
    assert.strictEqual(N.pick(list, "Mail"), "Mail");
    assert.strictEqual(N.pick(list, "Gone"), "Discord");
    assert.strictEqual(N.pick([], "Mail"), "");
    assert.deepStrictEqual(J(N.itemsOf(list, "Discord")), [1, 2]);
    assert.deepStrictEqual(J(N.itemsOf(list, "Nope")), []);
});

test("age", () => {
    const now = Date.UTC(2026, 11, 25, 12, 0);
    assert.strictEqual(N.age(now - 20000, now), "now");
    assert.strictEqual(N.age(now - 5 * 60000, now), "5m");
    assert.strictEqual(N.age(now - 3 * 3600000, now), "3h");
    assert.strictEqual(N.age(now - 75 * 60000, now), "1h");
    assert.match(N.age(now - 3 * 86400000, now), /^\d{1,2} [A-Z][a-z]{2}$/);
});

test("plain text, initials and a steady colour", () => {
    assert.strictEqual(N.plain("<b>Hi</b><br>there &amp; you"), "Hi\nthere & you");
    assert.strictEqual(N.plain(null), "");
    assert.strictEqual(N.initials("Discord"), "DI");
    assert.strictEqual(N.initials("Visual Studio Code"), "VS");
    assert.deepStrictEqual(J(N.tint("Discord")), J(N.tint("Discord")));
    assert.strictEqual(N.tint("x").length, 2);
});

test("buttons: no reply or default, at most three", () => {
    const acts = [{ identifier: "default" }, { identifier: "inline-reply" }, { identifier: "a" }, { identifier: "b" }, { identifier: "c" }, { identifier: "d" }];
    assert.deepStrictEqual(J(N.buttons(acts).map(a => a.identifier)), ["a", "b", "c"]);
    assert.strictEqual(N.buttons(null).length, 0);
});

test("swipe to dismiss", () => {
    assert.strictEqual(N.swipeDismiss(40, 100), false);
    assert.strictEqual(N.swipeDismiss(-60, 100), true);
    assert.strictEqual(N.swipeDismiss(100, 500), false);
    assert.strictEqual(N.swipeDismiss(160, 500), true);
});

const src2 = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchnotif/notchnotif.js"), "utf8").replace(".pragma library", "");
const C2 = {};
vm.runInNewContext(src2 + "\nthis.S={CARD_W,ROW_GAP,PEEK,MAX_PEEK,SLIDE,stackX,spreadX,cardPos,rowWidth,STACK_TOP,CARD_HC,HEIGHT,MARGIN};", C2);
const S = C2.S;

test("stacks: folded, the newest on top and two peeking down-right; more stay hidden", () => {
    const top = S.cardPos(1, 0, -1, 0), p1 = S.cardPos(1, 1, -1, 0), p3 = S.cardPos(1, 3, -1, 0);
    assert.strictEqual(top.x, S.stackX(1));
    assert.strictEqual(top.front, true);
    assert.strictEqual(p1.x, S.stackX(1) + S.PEEK.x);
    assert.strictEqual(p1.y, S.PEEK.y);
    assert.ok(p1.scale < 1 && p1.opacity < 1 && p1.z < top.z);
    assert.strictEqual(p1.front, false);
    assert.strictEqual(p3.shown, false);
    assert.strictEqual(p3.x, S.stackX(1) + S.MAX_PEEK * S.PEEK.x);   // a hidden card waits behind the last peek
    assert.ok(S.stackX(1) >= S.CARD_W + S.PEEK.x * S.MAX_PEEK);   // a stack's peeks never touch the next
});

test("stacks: tapping one spreads its cards in a row; the others slide away and fade", () => {
    const a = S.cardPos(2, 0, 2, 1), b = S.cardPos(2, 3, 2, 1), other = S.cardPos(0, 0, 2, 1);
    assert.strictEqual(a.x, 0);
    assert.strictEqual(b.x, S.spreadX(3));
    assert.strictEqual(b.shown, true);
    assert.strictEqual(b.front, true);
    assert.strictEqual(b.scale, 1);
    assert.strictEqual(other.opacity, 0);
    assert.strictEqual(other.x, S.stackX(0) + S.SLIDE);
    const half = S.cardPos(2, 0, 2, 0.5);
    assert.strictEqual(half.x, S.stackX(2) / 2);                   // half way there
});

test("stacks: the row's width follows", () => {
    assert.strictEqual(S.rowWidth([], -1, 0), 0);
    assert.strictEqual(S.rowWidth([3, 1], -1, 0), S.stackX(1) + S.CARD_W + S.PEEK.x * S.MAX_PEEK);
    assert.strictEqual(S.rowWidth([3, 1], 0, 1), S.spreadX(2) + S.CARD_W);
    const folded = S.rowWidth([3, 1], -1, 0), spread = S.rowWidth([3, 1], 0, 1);
    assert.strictEqual(S.rowWidth([3, 1], 0, 0.5), (folded + spread) / 2);
    assert.ok(S.STACK_TOP + S.CARD_HC + S.PEEK.y * S.MAX_PEEK <= S.HEIGHT - S.MARGIN);   // fits the island
});
