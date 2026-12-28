// The island's notification pop-up (qi/yemi/notchnotifpop/notifpop.js): looks, sizes, words, buttons.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchnotifpop/notifpop.js"), "utf8").replace(".pragma library", "");
const P = {};
vm.runInNewContext(src + "\nthis.out = { LOOKS, look, CARD_W, LINE_W, LINE_H, PEEK_Y, PAGER_H, grown, width, peeks, height, guess, pageLabel, moreLabel, plain, line, message, buttons, opener, step, findCode, progressOf, laterAt, LATER };", P);
const X = P.out;
const J = v => JSON.parse(JSON.stringify(v));

test("looks: drop is the default, unknown falls back", () => {
    assert.deepStrictEqual(J(X.LOOKS), ["drop", "glance", "stack"]);
    assert.strictEqual(X.look("glance"), "glance");
    assert.strictEqual(X.look("stack"), "stack");
    assert.strictEqual(X.look("nope"), "drop");
    assert.strictEqual(X.look(undefined), "drop");
});

test("glance grows on hover, a tap or a reply; the other looks are always the card", () => {
    assert.strictEqual(X.grown("glance", false, false, false), false);
    assert.strictEqual(X.grown("glance", true, false, false), true);
    assert.strictEqual(X.grown("glance", false, true, false), true);
    assert.strictEqual(X.grown("glance", false, false, true), true);
    assert.strictEqual(X.grown("drop", false, false, false), true);
    assert.strictEqual(X.grown("stack", false, false, false), true);
});

test("width: the one line is narrower than the card", () => {
    assert.strictEqual(X.width("glance", false), X.LINE_W);
    assert.strictEqual(X.width("glance", true), X.CARD_W);
    assert.strictEqual(X.width("drop", false), X.CARD_W);
    assert.ok(X.LINE_W < X.CARD_W);
});

test("peeks: the cards after the front one, at most two", () => {
    assert.strictEqual(X.peeks(1, 0), 0);
    assert.strictEqual(X.peeks(2, 0), 1);
    assert.strictEqual(X.peeks(5, 0), 2);
    assert.strictEqual(X.peeks(5, 3), 1);
    assert.strictEqual(X.peeks(5, 4), 0);
});

test("guess: the size to aim for before the card has loaded, never an empty strip", () => {
    assert.strictEqual(X.guess("drop"), 132);
    assert.strictEqual(X.guess("stack"), 132);
    assert.strictEqual(X.guess("glance"), X.LINE_H);
});

test("height: the line, the card, the stack with peeks and pager", () => {
    assert.strictEqual(X.height("glance", false, 120, 1, 0), X.LINE_H);
    assert.strictEqual(X.height("glance", true, 120, 1, 0), 120);
    assert.strictEqual(X.height("drop", true, 120, 3, 0), 120);
    assert.strictEqual(X.height("stack", true, 120, 1, 0), 120);
    assert.strictEqual(X.height("stack", true, 120, 3, 0), 120 + 2 * X.PEEK_Y + X.PAGER_H + 8);
});

test("labels: 2 of 3 and +2 more, nothing for one", () => {
    assert.strictEqual(X.pageLabel(1, 3), "2 of 3");
    assert.strictEqual(X.pageLabel(0, 1), "");
    assert.strictEqual(X.moreLabel(3), "+2 more");
    assert.strictEqual(X.moreLabel(1), "");
});

test("words: markup out, one line joins title and message", () => {
    assert.strictEqual(X.plain("<b>Hi</b> &amp; bye<br/>there"), "Hi & bye there");
    assert.strictEqual(X.line("Tolu", "Are we on?"), "Tolu: Are we on?");
    assert.strictEqual(X.line("", "Only words"), "Only words");
    assert.strictEqual(X.line("Only title", ""), "Only title");
    assert.strictEqual(X.message(["a", "b", "c", "d"], "x"), "b\nc\nd");
    assert.strictEqual(X.message(["one"], "x"), "one");
    assert.strictEqual(X.message([], "the body"), "the body");
});

test("buttons: no reply, no default, no empty text, at most two; Open is the default", () => {
    const acts = [{ identifier: "default", text: "Open" }, { identifier: "inline-reply", text: "Reply" },
                  { identifier: "a", text: "Mark read" }, { identifier: "b", text: "" },
                  { identifier: "c", text: "Mute" }, { identifier: "d", text: "Archive" }];
    assert.deepStrictEqual(J(X.buttons(acts)).map(a => a.identifier), ["a", "c"]);
    assert.strictEqual(X.opener(acts).identifier, "default");
    assert.strictEqual(X.opener([{ identifier: "a" }]), null);
    assert.deepStrictEqual(J(X.buttons(null)), []);
});

test("step: through the stack, never past either end", () => {
    assert.strictEqual(X.step(0, 3, 1), 1);
    assert.strictEqual(X.step(2, 3, 1), 2);
    assert.strictEqual(X.step(0, 3, -1), 0);
    assert.strictEqual(X.step(2, 3, -1), 1);
});

test("code card: finds sign-in codes, ignores numbers without code words", () => {
    const f = (s, b) => { const r = P.out.findCode(s, b); return r ? J(r) : null; };
    assert.deepStrictEqual(f("GitHub", "Your sign-in code is 482913"), { copy: "482913", show: "482 913" });
    assert.deepStrictEqual(f("Bank", "Verification code: 482 913. Don't share it."), { copy: "482913", show: "482 913" });
    assert.deepStrictEqual(f("Steam", "Your Steam Guard login code: 5821"), { copy: "5821", show: "5821" });
    assert.deepStrictEqual(f("Google", "G-12345678 is your verification code"), { copy: "12345678", show: "12345678" });
    assert.deepStrictEqual(f("GitHub", "Your sign-in code is 482913. It expires in 10 minutes."), { copy: "482913", show: "482 913" });
    assert.strictEqual(f("Shop", "Your login total is 12.5000 today"), null);
    assert.strictEqual(f("Tolu", "See you at 8, room 4021"), null);
    assert.strictEqual(f("Mail", "Your code review is ready"), null);
    assert.strictEqual(f("Calendar", "Meeting code at 14:30"), null);
});

test("progress from the value hint, and when Later brings it back", () => {
    assert.strictEqual(P.out.progressOf({ value: 64 }), 0.64);
    assert.strictEqual(P.out.progressOf({ value: "100" }), 1);
    assert.strictEqual(P.out.progressOf({ value: 140 }), 1);
    assert.strictEqual(P.out.progressOf({}), -1);
    assert.strictEqual(P.out.progressOf(null), -1);
    const now = new Date(2026, 11, 26, 10, 0, 0).getTime();
    assert.strictEqual(P.out.laterAt("15m", now), now + 15 * 60000);
    assert.strictEqual(P.out.laterAt("1h", now), now + 3600000);
    assert.strictEqual(P.out.laterAt("tonight", now), new Date(2026, 11, 26, 20, 0, 0).getTime());
    const late = new Date(2026, 11, 26, 19, 30, 0).getTime();
    assert.strictEqual(P.out.laterAt("tonight", late), late + 3600000);
    assert.deepStrictEqual(J(P.out.LATER).map(x => x.text), ["15 min", "1 hour", "Tonight"]);
});
