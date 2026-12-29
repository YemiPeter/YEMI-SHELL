.pragma library
// YEMI-Shell: a notification arriving on the island (owner, 2026-12-26), in place of rosa's notification
// card and of the corner banners. Three looks, chosen by Flags.islandNotifPop:
//   "drop"   (A, the default): the notch drops down into one lifted card: who, the message, a reply box or
//            Open and the app's buttons, X; "+N more" when others wait.
//   "glance" (B): the notch only widens to one line (face, words, app); hover or tap grows it into the card.
//   "stack"  (C): the card with the others peeking behind it; arrows go through them, Clear all empties it.
// Pure logic, tested in tests/js/notifpop.test.js.

var LOOKS = ["drop", "glance", "stack"];
function look(v) { return LOOKS.indexOf(v) >= 0 ? v : "drop"; }

var CARD_W = 440;          // the island's width for the card (A, C, and B once grown)
var LINE_W = 340;          // B's one line
var LINE_H = 34;           // B's one line, inside the island's margins
var PEEK_Y = 9;            // C: how far each card behind shows below the one in front
var MAX_PEEK = 2;
var PAGER_H = 34;          // C: the row under the card (arrows, "2 of 3", Clear all)

// B grows into the card when the pointer is on the island, after a tap, or while a reply is typed.
function grown(look, near, tapped, replying) {
    if (look !== "glance") return true;
    return !!(near || tapped || replying);
}

// The island's width for the pop-up.
function width(look, open) { return look === "glance" && !open ? LINE_W : CARD_W; }

// C: how many cards peek behind the one in front (the ones after it).
function peeks(total, page) { return Math.max(0, Math.min(MAX_PEEK, (total | 0) - (page | 0) - 1)); }

// The island's height for the pop-up: the card's own height, plus C's peeks and pager.
function height(look, open, cardH, total, page) {
    if (look === "glance" && !open) return LINE_H;
    if (look === "stack") return cardH + peeks(total, page) * PEEK_Y + (total > 1 ? PAGER_H + 8 : 0);
    return cardH;
}

// The height to aim for while the card is still loading: a card with a one-line message (or B's one line).
var CARD_H = 114, TILE_H = 132;       // straight on the island; the stack's tiles are higher
function guess(look) { return look === "glance" ? LINE_H : look === "stack" ? TILE_H : CARD_H; }

// "2 of 3" (C) and "+2 more" (A); nothing when it is the only one.
function pageLabel(page, total) { return total > 1 ? ((page | 0) + 1) + " of " + total : ""; }
function moreLabel(total) { return total > 1 ? "+" + (total - 1) + " more" : ""; }

// Markup and entities out, lines joined: what the one line and the card show.
function plain(text) {
    return String(text || "").replace(/<br\s*\/?\s*>/gi, " ").replace(/<[^>]*>/g, "")
        .replace(/&amp;/g, "&").replace(/&lt;/g, "<").replace(/&gt;/g, ">").replace(/&quot;/g, "\"")
        .replace(/&#39;/g, "'").replace(/\s+/g, " ").trim();
}

// B's one line: "Tolu: Are we still on?"; the title alone, or the message alone, when one is empty.
function line(summary, body) {
    var s = plain(summary), b = plain(body);
    if (s && b) return s + ": " + b;
    return s || b;
}

// What the card shows as its message: the last few messages of a chat (newest last), else the body.
function message(msgs, body) {
    var list = Array.prototype.slice.call(msgs || []).map(plain).filter(function (m) { return m !== ""; });
    if (list.length > 1) return list.slice(-3).join("\n");
    return list.length ? list[0] : plain(body);
}

// The buttons the card offers besides Open and the reply box (the default action is Open).
function buttons(actions) {
    var out = [], list = Array.prototype.slice.call(actions || []);
    for (var i = 0; i < list.length; i++) {
        var a = list[i];
        if (!a || !a.text || a.identifier === "inline-reply" || a.identifier === "default") continue;
        out.push(a);
    }
    return out.slice(0, 2);
}

// The default action (what Open runs), or null.
function opener(actions) {
    var list = Array.prototype.slice.call(actions || []);
    for (var i = 0; i < list.length; i++) if (list[i] && list[i].identifier === "default") return list[i];
    return null;
}

// A wheel or arrow step through C's cards, kept inside the stack; the same page when it would leave it.
function step(page, total, dir) { return Math.max(0, Math.min((total | 0) - 1, (page | 0) + (dir < 0 ? -1 : 1))); }

// A sign-in code in a notification (owner, 2026-12-26, "code card"): when the words speak of a code (code, OTP,
// verification, PIN, 2FA, sign in, log in, security) and hold 4 to 8 digits, the code to copy and how to show
// it ("482 913"); null otherwise. Never copied by itself: the card's Copy code key does that.
var CODE_WORDS = /\b(code|codes|otp|verification|verify|passcode|pin|one[- ]time|2fa|two[- ]factor|sign[- ]?in|log[- ]?in|login|security)\b/i;
function findCode(summary, body) {
    var text = plain(summary) + " " + plain(body);
    if (!CODE_WORDS.test(text)) return null;
    var m = text.match(/(?:^|[^\d])(\d{3})[ -](\d{3})(?!\d)/) || null;
    var digits = m ? m[1] + m[2] : null;
    if (!digits) {
        var all = text.match(/(?:^|[^\d.,:\/])(\d{4,8})(?!\d|[.,:\/]\d)/);
        digits = all ? all[1] : null;
    }
    if (!digits) return null;
    var show = digits.length === 6 ? digits.slice(0, 3) + " " + digits.slice(3) : digits;
    return { copy: digits, show: show };
}

// Progress (owner, 2026-12-26, "progress card"): apps that send a progress value (the "value" hint, 0 to 100:
// downloads, copies, builds) show a bar that fills as the same notification is replaced. 0..1, or -1 for none.
function progressOf(hints) {
    if (!hints || hints.value === undefined || hints.value === null || hints.value === "") return -1;
    var v = Number(hints.value);
    return isFinite(v) ? Math.max(0, Math.min(100, v)) / 100 : -1;
}

// Remind me later (owner, 2026-12-26): when a notification comes back. "15m" and "1h" from now; "tonight" at
// 20:00 today, or in an hour when it is already past 19:00.
var LATER = [{ key: "15m", text: "15 min" }, { key: "1h", text: "1 hour" }, { key: "tonight", text: "Tonight" }];
function laterAt(key, now) {
    var t = Number(now);
    if (key === "15m") return t + 15 * 60000;
    if (key === "1h") return t + 60 * 60000;
    var d = new Date(t), eight = new Date(d.getFullYear(), d.getMonth(), d.getDate(), 20, 0, 0, 0).getTime();
    return eight - t >= 60 * 60000 ? eight : t + 60 * 60000;
}
