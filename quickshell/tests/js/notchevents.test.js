// The island's small pop-ups (qi/yemi/notchevents/notchevents.js): looks, words, workspace numbers, charge.
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchevents/notchevents.js"), "utf8").replace(".pragma library", "");
const P = {};
vm.runInNewContext(src + "\nthis.out = { look, pillText, focusText, isFavourite, toggleFavourite, updates, updatesText, UPDATE_CMD, countIn, awaySummary, total, awayText, shotWhere, editCommand, lines, keyWord, deskNumbers, charge, initials, GOOD, BAD, WARN, SKY, MOON };", P);
const X = P.out;
const J = v => JSON.parse(JSON.stringify(v));

test("look: each kind its icon and colour; the accent otherwise", () => {
    assert.deepStrictEqual(J(X.look("clip", {}, "#abc")), { icon: "check", tint: X.GOOD });
    assert.strictEqual(X.look("focus", {}, "#abc").tint, X.MOON);
    assert.strictEqual(X.look("record", {}, "#abc").tint, X.BAD);
    assert.strictEqual(X.look("cmd", { status: "failed" }, "#abc").tint, X.BAD);
    assert.strictEqual(X.look("cmd", { status: "completed" }, "#abc").tint, X.GOOD);
    assert.strictEqual(X.look("peri", { fraction: 0.12 }, "#abc").tint, X.BAD);
    assert.strictEqual(X.look("peri", { fraction: 0.8 }, "#abc").tint, X.GOOD);
    assert.strictEqual(X.look("caps", {}, "#abc").glyph, "⇪");
    assert.deepStrictEqual(J(X.look("mystery", { icon: "star" }, "#abc")), { icon: "star", tint: "#abc" });
});

test("pill words", () => {
    assert.strictEqual(X.pillText("clip", { label: "npm   run\nbuild" }), "Copied · npm run build");
    assert.strictEqual(X.pillText("caps", { label: "Caps Lock" }), "Caps lock on");
    assert.strictEqual(X.pillText("caps", { label: "Caps off" }), "Caps lock off");
    assert.strictEqual(X.pillText("keys", { label: "FR" }), "Keyboard · FR");
    assert.strictEqual(X.pillText("route", { label: "AirPods Pro" }), "Now playing on · AirPods Pro");
    assert.strictEqual(X.pillText("focus", {}, true), "Do not disturb on");
    assert.strictEqual(X.pillText("focus", {}, false), "Do not disturb off");
    assert.strictEqual(X.pillText("print", { title: "Printing", label: "Sent to printer" }), "Sent to printer");
});

test("card lines: the main thing big, what it is under it", () => {
    assert.deepStrictEqual(J(X.lines({ title: "2:14", label: "2:14", subtitle: "Screen Recording" })), { main: "2:14", sub: "Screen Recording" });
    assert.deepStrictEqual(J(X.lines({ title: "Weather", label: "Rain in 20 min" })), { main: "Rain in 20 min", sub: "Weather" });
    assert.deepStrictEqual(J(X.lines({ title: "cargo build", label: "cargo build", subtitle: "Completed" })), { main: "cargo build", sub: "Completed" });
    assert.deepStrictEqual(J(X.lines({ title: "Alarm" })), { main: "Alarm", sub: "" });
});

test("key words", () => {
    assert.strictEqual(X.keyWord("pause"), "Pause");
    assert.strictEqual(X.keyWord("stop"), "Stop");
    assert.strictEqual(X.keyWord("dismiss"), "Dismiss");
    assert.strictEqual(X.keyWord(undefined), "");
});

test("workspace numbers: five round the new one, never below 1", () => {
    assert.deepStrictEqual(J(X.deskNumbers(1)), [1, 2, 3, 4, 5]);
    assert.deepStrictEqual(J(X.deskNumbers(3)), [1, 2, 3, 4, 5]);
    assert.deepStrictEqual(J(X.deskNumbers(7)), [5, 6, 7, 8, 9]);
    assert.deepStrictEqual(J(X.deskNumbers(0)), [1, 2, 3, 4, 5]);
});

test("charge and initials", () => {
    assert.strictEqual(X.charge({ fraction: 0.12 }), 0.12);
    assert.strictEqual(X.charge({ fraction: -1 }), -1);
    assert.strictEqual(X.charge({ fraction: 3 }), 1);
    assert.strictEqual(X.charge(null), -1);
    assert.strictEqual(X.initials("Ade Bello"), "AB");
    assert.strictEqual(X.initials("ade"), "AD");
});

test("held back, screenshot folder, edit command", () => {
    assert.strictEqual(X.focusText(true, 3), "Do not disturb on");
    assert.strictEqual(X.focusText(true, 0, "Game mode"), "Game mode on");
    assert.strictEqual(X.focusText(false, 3), "Do not disturb off · 3 held back");
    assert.strictEqual(X.focusText(false, 0), "Do not disturb off");
    assert.strictEqual(X.shotWhere("/home/u/Pictures/Screenshots"), "Saved to Screenshots");
    assert.strictEqual(X.shotWhere("/home/u/Desktop/"), "Saved to Desktop");
    assert.strictEqual(X.shotWhere(""), "Saved");
    const c = J(X.editCommand("/tmp/a b.png"));
    assert.strictEqual(c[0], "sh");
    assert.ok(c[2].includes("satty --filename") && c[2].includes("swappy -f"));
    assert.strictEqual(c[c.length - 1], "/tmp/a b.png");
});

test("while you were away: counts by app, most first, four pills at most", () => {
    let c = {};
    for (const a of ["WhatsApp", "Discord", "WhatsApp", "", "Mail", "WhatsApp", "Discord"]) c = X.countIn(c, a);
    assert.deepStrictEqual(J(c), { WhatsApp: 3, Discord: 2, Other: 1, Mail: 1 });
    assert.deepStrictEqual(J(X.awaySummary(c)), [{ app: "WhatsApp", count: 3 }, { app: "Discord", count: 2 }, { app: "Mail", count: 1 }, { app: "Other", count: 1 }]);
    c = X.countIn(c, "Steam");
    const s = J(X.awaySummary(c));
    assert.strictEqual(s.length, 4);
    assert.deepStrictEqual(s[3], { app: "Other", count: 2, more: true });
    assert.strictEqual(X.total(s), 8);
    assert.strictEqual(X.awayText(8), "8 new while you were away");
    const before = { A: 1 }; X.countIn(before, "A"); assert.deepStrictEqual(J(before), { A: 1 });
});

test("favourite people: whole names, any case; the star adds and removes", () => {
    assert.strictEqual(X.isFavourite(["Mum"], "WhatsApp", "mum"), true);
    assert.strictEqual(X.isFavourite(["Mum"], "WhatsApp", "Mum (2 messages)"), true);
    assert.strictEqual(X.isFavourite(["Mum"], "WhatsApp", "Mumford"), false);
    assert.strictEqual(X.isFavourite(["Tolu Ade"], "Discord", "tolu  ade"), true);
    assert.strictEqual(X.isFavourite([], "Mail", "Mum"), false);
    assert.deepStrictEqual(J(X.toggleFavourite(["Mum"], "Tolu")), ["Mum", "Tolu"]);
    assert.deepStrictEqual(J(X.toggleFavourite(["Mum", "Tolu"], "tolu")), ["Mum"]);
    assert.deepStrictEqual(J(X.toggleFavourite(null, "Mum")), ["Mum"]);
});

test("system updates: count and first names; the key waits for Enter and never runs by itself", () => {
    const u = J(X.updates("linux 6.1-1 -> 6.2-1\nmesa 1 -> 2\nfirefox 1 -> 2\nkitty 1 -> 2\n"));
    assert.deepStrictEqual(u, { count: 4, line: "linux, mesa, firefox +1" });
    assert.deepStrictEqual(J(X.updates("")), { count: 0, line: "" });
    assert.strictEqual(X.updatesText(1), "1 update ready");
    assert.strictEqual(X.updatesText(12), "12 updates ready");
    const cmd = J(X.UPDATE_CMD).join(" ");
    assert.ok(cmd.indexOf("read _; sudo pacman -Syu") > 0, "waits for Enter before pacman");
});
