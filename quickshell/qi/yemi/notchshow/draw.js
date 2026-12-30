.pragma library
.import "../notchbot/bot.js" as B
// YEMI-Shell: what the island's designs are drawn with (owner, 2026-12-30: "Now build them"; the approved drawings are in docs/island-drawings): the
// bot, the icons, the round keys, digits that roll, the line along the edge. Everything here only draws, on a Canvas; designs.js says what and when.
var INK = "#f3f5f4", DIM = "#a3acaa", BODY = "#16201d", FONT = "Inter", PI = Math.PI;
var ORANGE = "#ff9f0a", GREEN = "#34d399", RED = "#ff453a";
var actor = true, shade = 1;                     // the person has the bot; how much of it is there
function who(there, much) { actor = there; shade = much }
function body(col) { BODY = String(col).length === 9 ? "#" + String(col).slice(3) : String(col); }      // the island's own colour, for what is cut out of an icon
function cl(x) { return Math.max(0, Math.min(1, x)) }
function e(a, b, t) { var x = cl((t - a) / (b - a)); return x * x * (3 - 2 * x) }
function back(a, b, t) { var x = cl((t - a) / (b - a)) - 1; return 1 + 2.7 * x * x * x + 1.7 * x * x }
function mix(a, b, k) { return a + (b - a) * k }
function rgba(h, a) { return Qt.rgba(parseInt(h.substr(1, 2), 16) / 255, parseInt(h.substr(3, 2), 16) / 255, parseInt(h.substr(5, 2), 16) / 255, a) }
function blend(a, b, k) { var f = i => Math.round(mix(parseInt(a.substr(i, 2), 16), parseInt(b.substr(i, 2), 16), k)).toString(16).padStart(2, "0"); return "#" + f(1) + f(3) + f(5) }
function at(c, x, y, s, fn, rot, a) { c.save(); c.translate(x, y); if (rot) c.rotate(rot); c.scale(s, s); if (a !== undefined) c.globalAlpha *= a; fn(c); c.restore() }
function disc(c, x, y, r) { c.beginPath(); c.arc(x, y, r, 0, 2 * Math.PI); c.closePath() }
function rr(c, x, y, w, h, r) { r = Math.min(r, w / 2, h / 2); c.beginPath(); c.moveTo(x + r, y); c.lineTo(x + w - r, y); c.arc(x + w - r, y + r, r, -Math.PI / 2, 0); c.lineTo(x + w, y + h - r); c.arc(x + w - r, y + h - r, r, 0, Math.PI / 2); c.lineTo(x + r, y + h); c.arc(x + r, y + h - r, r, Math.PI / 2, Math.PI); c.lineTo(x, y + r); c.arc(x + r, y + r, r, Math.PI, 1.5 * Math.PI); c.closePath() }
function level(c, top, foot, p, on, off) { var g = c.createLinearGradient(0, top, 0, foot), k = Math.max(0.001, Math.min(0.998, 1 - p)); g.addColorStop(0, off); g.addColorStop(k, off); g.addColorStop(k + 0.001, on); g.addColorStop(1, on); return g }
function line(c, col, w) { c.strokeStyle = col; c.lineWidth = w; c.lineCap = "round"; c.lineJoin = "round" }
function ring(c, r, w, col, p) { line(c, rgba(col, 0.25), w); disc(c, 0, 0, r); c.stroke(); if (p > 0.002) { line(c, col, w); c.beginPath(); c.arc(0, 0, r, -Math.PI / 2, -Math.PI / 2 + 2 * Math.PI * Math.min(0.9999, p)); c.stroke() } }
function font(c, px, w) { c.font = (w || 600) + " " + px + "px \"" + FONT + "\""; c.textBaseline = "middle" }
function wide(c, s, px, w) { font(c, px, w); var d = c.measureText("0").width, n = 0; for (var i = 0; i < s.length; i++) n += /\d/.test(s[i]) ? d : c.measureText(s[i]).width; return n }
// a text whose digits all have the same width; was, p: characters that differ roll in from below
function say(c, s, x, y, px, col, o) {
    o = o || {}; var W = wide(c, s, px, o.w), d = c.measureText("0").width; if (o.right) x -= W; if (o.mid) x -= W / 2
    for (var i = 0; i < s.length; i++) { var ch = s[i], num = /\d/.test(ch), cw = num ? d : c.measureText(ch).width, old = o.was !== undefined ? (o.was[i] || " ") : ch
        c.fillStyle = col; c.textAlign = "center"
        if (old !== ch && o.p < 1) { var A = c.globalAlpha; c.globalAlpha = A * cl(1 - 1.6 * o.p); c.fillText(old, x + cw / 2, y + px * 0.05 - px * 0.7 * o.p); c.globalAlpha = A * cl(1.6 * o.p - 0.6); c.fillText(ch, x + cw / 2, y + px * 0.05 + px * 0.7 * (1 - o.p)); c.globalAlpha = A }
        else c.fillText(ch, x + cw / 2, y + px * 0.05)
        x += cw }
}
function word(c, s, x, y, px, col, o) { o = o || {}; font(c, px, o.w || 500); if (o.max) s = clip(c, s, o.max); c.fillStyle = col; c.textAlign = o.right ? "right" : o.mid ? "center" : "left"; c.fillText(s, x, y + px * 0.05) }
function clip(c, s, max) { s = String(s); if (c.measureText(s).width <= max) return s; while (s.length > 1 && c.measureText(s + "\u2026").width > max) s = s.slice(0, -1); return s.replace(/\s+$/, "") + "\u2026" }
function svg(c, l, col, thin) { c.beginPath(); c.path = l.d; if (l.full) { c.fillStyle = l.tone === "pink" ? "#ff7d95" : col; c.fill() } else { line(c, l.tone === "pink" ? "#ff7d95" : col, thin ? B.THIN : B.LINE); c.stroke() } }
function bot(c, x, y, mood, t, o) {
    if (!actor) return; o = o || {}; var f = B.face(mood), p = B.pose(f, t), lid = o.lid === undefined ? 1 : o.lid, col = o.col || INK
    c.save(); c.translate(x, y); c.scale((o.s || 1) * 36 / 81, (o.s || 1) * 36 / 81); c.globalAlpha *= shade * (o.a === undefined ? 1 : o.a); c.translate(p.x, p.y); c.rotate((p.turn * Math.PI / 180) + (o.rot || 0))
    if (f.blush) for (var s = -1; s < 2; s += 2) { c.fillStyle = "rgba(255,92,147,0.45)"; disc(c, s * f.cheeks.x, f.cheeks.y, 5); c.fill() }
    for (var i = 0; i < 2; i++) { var E = f.eyes[i]; if (o.hide === i) continue; c.save(); c.translate(E.x, E.y); c.scale(E.flip ? -1 : 1, Math.max(0.08, (E.blinks ? p.lid : 1) * lid)); svg(c, E, col); c.restore() }
    if (!o.nomouth) { c.save(); c.translate(0, f.mouth.y); svg(c, f.mouth, col, f.mouth.thin); c.restore() } c.restore()
}
// ── icons, in a box of 24 round 0,0 ──
var I = {
    timer: (p, col) => c => { ring(c, 10, 3, col, p); line(c, INK, 2.2); c.beginPath(); c.moveTo(0, 0); var a = -Math.PI / 2 + 2 * Math.PI * p; c.lineTo(5.6 * Math.cos(a), 5.6 * Math.sin(a)); c.stroke() },
    watch: (a, col, press) => c => { c.fillStyle = col; rr(c, -2.2, -13.4 + (press || 0) * 2, 4.4, 4, 1.4); c.fill(); line(c, col, 2.6); disc(c, 0, 1, 9.2); c.stroke(); line(c, INK, 2.2); c.beginPath(); c.moveTo(0, 1); c.lineTo(5.8 * Math.sin(a), 1 - 5.8 * Math.cos(a)); c.stroke() },
    tomato: (p, leaf) => c => { c.save(); c.beginPath(); c.path = "M0 -7.5C8 -10.5 11.5 -5 11.5 1C11.5 8 6 11.5 0 11.5C-6 11.5 -11.5 8 -11.5 1C-11.5 -5 -8 -10.5 0 -7.5Z"; c.fillStyle = level(c, -9, 11.5, p, "#ff6b57", "#57312b"); c.fill(); c.restore()
        c.save(); c.translate(0, -7.5); c.scale(leaf, leaf); c.fillStyle = "#58c472"; c.beginPath(); c.path = "M0 1.6C-1.5 -1 -5 -1 -7 0.6C-5.4 2.8 -2.4 3.4 0 1.6C2.4 3.4 5.4 2.8 7 0.6C5 -1 1.5 -1 0 1.6Z"; c.fill(); line(c, "#58c472", 1.8); c.beginPath(); c.moveTo(0, 1); c.lineTo(1.4, -4); c.stroke(); c.restore() },
    page: (col, n, flip) => c => { c.fillStyle = "#f3f5f4"; rr(c, -10, -9.5, 20, 20, 4.5); c.fill(); c.fillStyle = col; c.beginPath(); c.moveTo(-10, -3); c.lineTo(-10, -5); c.arc(-5.5, -5, 4.5, Math.PI, 1.5 * Math.PI); c.lineTo(5.5, -9.5); c.arc(5.5, -5, 4.5, 1.5 * Math.PI, 2 * Math.PI); c.lineTo(10, -3); c.closePath(); c.fill(); word(c, n, 0, 4.2, 10.5, "#16201d", { mid: 1, w: 700 }) },
    camera: (col) => c => { c.fillStyle = col; rr(c, -11, -6.5, 14.5, 13, 3.6); c.fill(); c.beginPath(); c.moveTo(5.2, -1.6); c.lineTo(10.6, -5); c.lineTo(10.6, 5); c.lineTo(5.2, 1.6); c.closePath(); c.fill() },
    dot: (k) => c => { c.fillStyle = rgba("#ff453a", 0.22 + 0.2 * k); disc(c, 0, 0, 9 + 2 * k); c.fill(); c.fillStyle = "#ff453a"; disc(c, 0, 0, 6); c.fill() },
    lens: (open, col) => c => { c.fillStyle = "#0b1110"; disc(c, 0, 0, 10.6); c.fill(); line(c, col, 2.4); disc(c, 0, 0, 10.2); c.stroke(); c.fillStyle = rgba(col, 0.9); disc(c, 0, 0, 1 + 5 * open); c.fill(); c.fillStyle = "#ffffff"; disc(c, -2 * open, -2.2 * open, 1.5 * open); c.fill() },
    tray: (col) => c => { line(c, col, 2.6); c.beginPath(); c.moveTo(-9.5, 3); c.lineTo(-9.5, 7); c.arc(-6.5, 7, 3, Math.PI, Math.PI / 2, true); c.lineTo(6.5, 10); c.arc(6.5, 7, 3, Math.PI / 2, 0, true); c.lineTo(9.5, 3); c.stroke() },
    moon: (col) => c => { c.fillStyle = col; c.beginPath(); c.path = "M9.5 3.2A10 10 0 1 1 -1.8 -9.8A8.2 8.2 0 0 0 9.5 3.2Z"; c.fill() },
    cup: (p, t, col) => c => { line(c, "#f3e6d8", 2.2); c.beginPath(); c.arc(7.6, 3, 3.6, -Math.PI / 2, Math.PI / 2); c.stroke(); c.save(); c.beginPath(); c.path = "M-9 -4H7V4A6 6 0 0 1 1 10H-3A6 6 0 0 1 -9 4Z"; c.fillStyle = level(c, -4, 10, p, col, "#4a3b30"); c.fill(); c.restore(); c.beginPath(); c.path = "M-9 -4H7V4A6 6 0 0 1 1 10H-3A6 6 0 0 1 -9 4Z"; line(c, "#f3e6d8", 2); c.stroke()
        for (var i = 0; i < 2; i++) { var k = (t * 0.7 + i * 0.5) % 1; line(c, Qt.rgba(1, 1, 1, 0.7 * Math.sin(Math.PI * k)), 1.8); c.beginPath(); var X = -4 + 6 * i, Y = -6 - 4 * k; c.moveTo(X, Y); c.bezierCurveTo(X + 2, Y - 1.5, X - 2, Y - 3, X, Y - 4.5); c.stroke() } },
    flame: (t, k) => c => { c.save(); c.scale(1, 0.92 + 0.08 * Math.sin(t * 9)); c.translate(0, 0.6 * Math.sin(t * 7)); var g = c.createLinearGradient(0, 11, 0, -11); g.addColorStop(0, "#ff3b2f"); g.addColorStop(1, "#ffb340"); c.fillStyle = g; c.beginPath(); c.path = "M0.6 -12C2.6 -7 8.6 -4 8.6 3A8.6 8.6 0 0 1 -8.6 3C-8.6 -0.6 -6.6 -3 -5 -5C-4.4 -3 -3.4 -2 -2.2 -1.8C-2.6 -5.4 -1.8 -9.4 0.6 -12Z"; c.fill(); c.fillStyle = "#ffe08a"; c.beginPath(); c.path = "M0.3 -1C1.4 1.4 4 2.6 4 6A4 4 0 0 1 -4 6C-4 3.6 -1.4 2 0.3 -1Z"; c.fill(); c.restore() }
}
// glyphs of the round keys, in 24
var K = {
    pause: (c, col) => { c.fillStyle = col; rr(c, -6, -7, 4, 14, 1.6); c.fill(); rr(c, 2, -7, 4, 14, 1.6); c.fill() }, stop: (c, col) => { c.fillStyle = col; rr(c, -6, -6, 12, 12, 3); c.fill() },
    x: (c, col) => { line(c, col, 2.8); c.beginPath(); c.moveTo(-5, -5); c.lineTo(5, 5); c.moveTo(5, -5); c.lineTo(-5, 5); c.stroke() }, plus: (c, col) => word(c, "+1", 0, 0, 13, col, { mid: 1, w: 700 }),
    lap: (c, col) => { line(c, col, 2.4); c.beginPath(); c.moveTo(-5, 8); c.lineTo(-5, -7); c.stroke(); c.fillStyle = col; c.beginPath(); c.path = "M-5 -7H6L3 -3L6 1H-5Z"; c.fill() }, skip: (c, col) => { c.fillStyle = col; c.beginPath(); c.path = "M-6 -6.5L3 0L-6 6.5Z"; c.fill(); rr(c, 4, -6.5, 3, 13, 1.4); c.fill() },
    mute: (c, col) => { c.fillStyle = col; rr(c, -3, -9, 6, 11, 3); c.fill(); line(c, col, 2); c.beginPath(); c.arc(0, -1, 6, 0, Math.PI); c.moveTo(0, 5); c.lineTo(0, 8.5); c.stroke(); line(c, col, 2.4); c.beginPath(); c.moveTo(-8, -8); c.lineTo(8, 8); c.stroke() },
    off: (c, col) => { line(c, col, 2.6); c.beginPath(); c.arc(0, 1, 7, -Math.PI / 2 + 0.7, 1.5 * Math.PI - 0.7); c.stroke(); c.beginPath(); c.moveTo(0, -8); c.lineTo(0, -1); c.stroke() }
}
function bars(c, x, y, h, t, col) { for (var i = 0; i < 5; i++) { var k = 0.25 + 0.75 * Math.abs(Math.sin(t * (4 + i * 0.7) + i * 1.3)); c.fillStyle = col; rr(c, x - 4.6 * (5 - i), y - h * k / 2, 3, h * k, 1.5); c.fill() } }

function progress(c, x, y, w, p, col) { c.fillStyle = Qt.rgba(1, 1, 1, 0.14); rr(c, x, y - 3, w, 6, 3); c.fill(); p = cl(p); c.fillStyle = col; rr(c, x, y - 3, Math.max(6, w * p), 6, 3); c.fill(); c.fillStyle = rgba(col, 0.35); disc(c, x + w * p, y, 9); c.fill(); c.fillStyle = "#ffffff"; disc(c, x + w * p, y, 4.6); c.fill() }
function rim(c, G, p) {
    var w = G.w, h = G.h, r = G.notch ? G.r : h / 2, i = 1.4, R = r - i, H = Math.PI / 2
    var segs = G.notch ? [["l", i, 0, i, h - r], ["a", r, h - r, Math.PI, -1], ["l", r, h - i, w - r, h - i], ["a", w - r, h - r, H, -1], ["l", w - i, h - r, w - i, 0]]
        : [["a", r, r, Math.PI, 1], ["l", r, i, w - r, i], ["a", w - r, r, -H, 2], ["l", w - r, h - i, r, h - i], ["a", r, r, H, 1]]
    var len = segs.map(s => s[0] === "l" ? Math.abs(s[3] - s[1]) + Math.abs(s[4] - s[2]) : H * R * Math.abs(s[4])), left = p * len.reduce((a, b) => a + b, 0), first = true; c.beginPath()
    for (var n = 0; n < segs.length && left > 0; n++) { var s = segs[n], k = Math.min(1, left / len[n]), m = s[0] === "l" ? 1 : 16
        for (var j = first ? 0 : 1; j <= m; j++) { var f = k * j / m, a = s[3] + s[4] * H * f, x = s[0] === "l" ? mix(s[1], s[3], f) : s[1] + R * Math.cos(a), y = s[0] === "l" ? mix(s[2], s[4], f) : s[2] + R * Math.sin(a); if (first) { c.moveTo(x, y); first = false } else c.lineTo(x, y) } left -= len[n] } }
function outline(c, G) {
    var w = G.w, h = G.h, r = G.r, f = 6; if (!G.notch) return rr(c, 0, 0, w, h, h / 2)
    c.beginPath(); c.moveTo(-f, 0); c.quadraticCurveTo(0, 0, 0, f); c.lineTo(0, h - r); c.quadraticCurveTo(0, h, r, h); c.lineTo(w - r, h); c.quadraticCurveTo(w, h, w, h - r); c.lineTo(w, f); c.quadraticCurveTo(w, 0, w + f, 0); c.closePath() }
// the line along the edge. Notch: from the very top of the left side, down, along the foot and up to the top of the right side.
// Capsule: from its left tip, over the top to the right and back underneath.
function rim(c, G, p) {
    var w = G.w, h = G.h, r = G.notch ? G.r : h / 2, i = 1.4, R = r - i, H = Math.PI / 2
    var segs = G.notch ? [["l", i, 0, i, h - r], ["a", r, h - r, Math.PI, -1], ["l", r, h - i, w - r, h - i], ["a", w - r, h - r, H, -1], ["l", w - i, h - r, w - i, 0]]
        : [["a", r, r, Math.PI, 1], ["l", r, i, w - r, i], ["a", w - r, r, -H, 2], ["l", w - r, h - i, r, h - i], ["a", r, r, H, 1]]
    var len = segs.map(s => s[0] === "l" ? Math.abs(s[3] - s[1]) + Math.abs(s[4] - s[2]) : H * R * Math.abs(s[4])), left = p * len.reduce((a, b) => a + b, 0), first = true; c.beginPath()
    for (var n = 0; n < segs.length && left > 0; n++) { var s = segs[n], k = Math.min(1, left / len[n]), m = s[0] === "l" ? 1 : 16
        for (var j = first ? 0 : 1; j <= m; j++) { var f = k * j / m, a = s[3] + s[4] * H * f, x = s[0] === "l" ? mix(s[1], s[3], f) : s[1] + R * Math.cos(a), y = s[0] === "l" ? mix(s[2], s[4], f) : s[2] + R * Math.sin(a); if (first) { c.moveTo(x, y); first = false } else c.lineTo(x, y) } left -= len[n] } }
function island(c, it, notch, t, cx, y, k) {
    var o = e(1.1, 1.5, t) - e(4, 4.4, t), a = Z.size(notch ? "notch" : "capsule", "small", 1080), b = Z.size(notch ? "notch" : "capsule", "mid", 1080), G = { notch: notch, w: mix(a.w, b.w, o), h: mix(a.h, b.h, o), r: mix(a.r, b.r, o), cy: 18, o: o }
    var pad = mix(a.pad, notch ? 24 : a.pad, o); G.lx = pad + 11; G.rx = G.w - pad; G.bx = B.place(notch ? 1 : 0, G.w, 36)
    c.save(); c.translate(cx - G.w * k / 2, y); c.scale(k, k); outline(c, G); c.fillStyle = BODY; c.fill()
    if (!notch) { line(c, Qt.rgba(1, 1, 1, 0.07), 1); c.stroke() }
    c.save(); outline(c, G); c.clip()
    if (it.sparks && t > 1) for (var i = 0; i < 9; i++) { var q = (t * 0.55 + i * 0.37) % 1, X = (i * 0.618 % 1) * G.w; c.fillStyle = Qt.rgba(1, 0.55, 0.2, 0.55 * Math.sin(Math.PI * q) * e(1, 1.5, t)); disc(c, X + 4 * Math.sin(t * 3 + i), G.h * (1.05 - q), 1.3); c.fill() }
    var small = notch ? 1 : 1 - e(0, 0.35, o)
    if (small > 0.01) { c.save(); c.globalAlpha *= small
        if (it.intro && t < 1.15) it.intro(c, G, t)
        if (it.left) it.left(c, G, t)
        if (it.icon && t >= it.leftAt) at(c, G.lx, G.cy, 1, it.icon(t), 0, it.leftAt > 0.25 ? 1 : e(it.leftAt, it.leftAt + 0.2, t))
        if (it.word && t > 0.85) word(c, it.word, G.lx + 18, G.cy, it.word === "REC" ? 12 : 14.5, rgba(it.word === "REC" ? "#ff6a60" : "#c9c4ff", it.word === "REC" ? e(1.15, 1.35, t) : e(0.85, 1.05, t)), { w: 700 })
        if (it.right && t > it.rightAt) { var q2 = back(it.rightAt, it.rightAt + 0.35, t); c.save(); c.globalAlpha *= cl(q2 * 1.4) * (it.big && notch ? 1 - e(0.2, 0.6, o) : 1); c.translate(0, 8 * (1 - q2)); it.right(c, G, t); c.restore() }
        if (it.big && notch && o > 0.4) bot(c, G.bx, G.cy, it.big, t, { a: e(0.45, 0.9, o) })
        if (it.stay) { bot(c, G.bx, G.cy, it.mood(t), t % 8); if (it.zz && t > 1) for (var z = 0; z < 2; z++) { var zq = (t * 0.4 + z * 0.5) % 1; font(c, 7 + 2 * zq, 700); c.fillStyle = Qt.rgba(0.79, 0.77, 1, Math.sin(Math.PI * zq)); c.textAlign = "center"; c.fillText("z", G.bx - 14 - 5 * zq, G.cy - 2 - 9 * zq) } }
        c.restore() }
    var d = e(0.45, 1, o); if (d > 0.01) { c.save(); c.globalAlpha *= d; c.translate(0, 10 * (1 - d)); (notch ? it.notch : it.capsule)(c, G, t, d); c.restore() }
    if (it.edge && o > 0.3) { c.save(); c.globalAlpha *= e(0.4, 1, o); rim(c, G, it.edge(t)); line(c, it.col, 2.4); c.stroke(); c.restore() }
    c.restore(); c.restore()
}
// A round key. Red is for ending something, white for the quiet ones, the design's own colour for the rest; it gives way while it is pressed.
function key(c, k, x, y, r, col) {
    if (k === "join") { c.fillStyle = "#34d399"; rr(c, x - 2 * r - 10, y - r * 0.86, 2 * r + 28, 1.72 * r, r); c.fill(); word(c, "Join", x - r + 4, y, 15, "#06231a", { mid: 1, w: 700 }); return }
    if (k === "hang") return hang(c, x, y, r); if (k === "take") return take(c, x, y, r, 0);
    var end = k === "x" || k === "stop" || k === "eject" && col === RED, quiet = !end && (!col || col === INK);
    c.fillStyle = end ? rgba(RED, 0.24) : quiet ? Qt.rgba(1, 1, 1, 0.13) : rgba(col, 0.24); disc(c, x, y, r); c.fill()
    at(c, x, y, r / 19, () => K[k](c, end ? "#ff5a50" : quiet ? INK : col))
}
function p(c, d, fill, col, w) { c.beginPath(); c.path = d; if (fill) { c.fillStyle = fill; c.fill() } if (col) { line(c, col, w || 2.2); c.stroke() } }
function tick(c, k, col, w) { if (k <= 0) return; var a = Math.min(1, k / 0.35), b = cl((k - 0.35) / 0.65); line(c, col, w || 2.8); c.beginPath(); c.moveTo(-5, 0.4); c.lineTo(mix(-5, -1.4, a), mix(0.4, 4, a)); if (b > 0) c.lineTo(mix(-1.4, 5.6, b), mix(4, -4.4, b)); c.stroke() }
function handset(c, col, rot) { c.save(); c.rotate(rot); line(c, col, 4.4); c.beginPath(); c.moveTo(-7, 2); c.quadraticCurveTo(0, -5.5, 7, 2); c.stroke(); c.fillStyle = col; rr(c, -9.6, 0.5, 5.6, 6, 2); c.fill(); rr(c, 4, 0.5, 5.6, 6, 2); c.fill(); c.restore() }
function leaf(c, x, y, col, edge) { c.fillStyle = col; rr(c, x - 6, y - 8, 12, 16, 3); c.fill(); if (edge) { line(c, edge, 1.6); c.stroke() } }
function monitor(c, x, y, w, h, col, fill) { rr(c, x - w / 2, y - h / 2, w, h, 2.4); if (fill) { c.fillStyle = fill; c.fill() } line(c, col, 2); c.stroke(); c.beginPath(); c.moveTo(x - 3, y + h / 2 + 3.4); c.lineTo(x + 3, y + h / 2 + 3.4); c.stroke() }
var ic = {
    alarm: (t, sh) => c => { c.rotate(Math.sin(t * 42) * 0.16 * sh); c.fillStyle = "#ffd60a"; for (var s = -1; s < 2; s += 2) { c.save(); c.translate(s * 7, -7.6); c.rotate(s * 0.7); c.beginPath(); c.arc(0, 0, 3.8, PI, 0); c.closePath(); c.fill(); c.restore(); line(c, "#ffd60a", 2.2); c.beginPath(); c.moveTo(s * 5.4, 8.4); c.lineTo(s * 7.4, 11); c.stroke() } line(c, "#ffd60a", 2.6); disc(c, 0, 1, 8.6); c.stroke(); line(c, INK, 2.1); c.beginPath(); c.moveTo(0, -4); c.lineTo(0, 1); c.lineTo(3.4, 3); c.stroke() },
    note: k => c => { p(c, "M-9 -6A3 3 0 0 1 -6 -9H6A3 3 0 0 1 9 -6V3L3 9H-6A3 3 0 0 1 -9 6Z", "#7ee8c4"); p(c, "M9 3H5A2 2 0 0 0 3 5V9Z", "#3fae8b"); c.save(); c.scale(0.8, 0.8); c.translate(-0.8, -0.6); tick(c, k, "#0e3a2c", 2.8); c.restore() },
    avatar: letter => c => { var g = c.createLinearGradient(0, -11, 0, 11); g.addColorStop(0, "#ffb38a"); g.addColorStop(1, "#e0607e"); c.fillStyle = g; disc(c, 0, 0, 11); c.fill(); word(c, letter || "?", 0, 0, (letter || "").length > 1 ? 10 : 12.5, "#fff", { mid: 1, w: 700 }) },
    shot: play => c => { c.fillStyle = "#f3f5f4"; rr(c, -11, -8.5, 22, 17, 4); c.fill(); var g = c.createLinearGradient(0, -7, 0, 7); g.addColorStop(0, play ? "#ff8a80" : "#7fc4ff"); g.addColorStop(1, play ? "#c2314a" : "#c9e9ff"); c.fillStyle = g; rr(c, -9.4, -6.9, 18.8, 13.8, 2.8); c.fill(); if (play) p(c, "M-2.6 -4L4.4 0L-2.6 4Z", "#fff"); else { c.fillStyle = "#ffe08a"; disc(c, 4.4, -3, 2); c.fill(); p(c, "M-8.8 6.8L-3 -1L1 4L3.4 1.4L8.8 6.8Z", "#3f8f6b") } },
    sheets: k => c => { leaf(c, 3 * k, 1.8 * k, "#8d9b97"); leaf(c, -3 * k, -1.8 * k, INK, BODY); line(c, "#9aa8a4", 1.6); c.beginPath(); for (var i = 0; i < 3; i++) { c.moveTo(-3 * k - 3, -1.8 * k - 3.6 + 3.6 * i); c.lineTo(-3 * k + (i === 2 ? 0.6 : 3), -1.8 * k - 3.6 + 3.6 * i) } c.stroke() },
    got: (k, col) => c => { I.tray(col)(c); c.save(); c.translate(0, -2.4); tick(c, k, col, 3); c.restore() },
    term: (k, t) => c => { var col = blend("#c9d3d0", GREEN, cl(k * 2)); rr(c, -11, -8.5, 22, 17, 4.4); c.fillStyle = rgba(col, 0.16); c.fill(); line(c, col, 2); c.stroke(); if (k <= 0) { line(c, INK, 2.2); c.beginPath(); c.moveTo(-6.4, -3.6); c.lineTo(-2.6, 0); c.lineTo(-6.4, 3.6); c.stroke(); if (t * 2.4 % 1 < 0.6) { c.beginPath(); c.moveTo(1, 3.6); c.lineTo(6, 3.6); c.stroke() } } else { c.save(); c.scale(0.82, 0.82); tick(c, k, GREEN, 3); c.restore() } },
    printer: t => c => { var k = t * 0.55 % 1; c.fillStyle = "#f3f5f4"; rr(c, -6, 1, 12, 3 + 7.5 * k, 1.4); c.fill(); line(c, "#9aa8a4", 1.4); for (var i = 0; i < 2; i++) if (k > 0.35 + 0.35 * i) { c.beginPath(); c.moveTo(-3.4, 4.6 + 3 * i); c.lineTo(3.4, 4.6 + 3 * i); c.stroke() } c.fillStyle = "#cfd8d5"; rr(c, -6, -10.5, 12, 6, 1.6); c.fill(); c.fillStyle = "#b9a5ff"; rr(c, -10.5, -6, 21, 8.4, 3); c.fill(); c.fillStyle = "#4b3d86"; disc(c, 6.6, -2, 1.3); c.fill() },
    turn: a => c => { c.rotate(a); for (var i = 0; i < 2; i++) { c.save(); c.rotate(PI * i); line(c, "#8b9dff", 2.8); c.beginPath(); c.arc(0, 0, 8.6, 0.25, PI - 0.45); c.stroke(); p(c, "M-11.8 5L-9.4 -0.6L-4.8 3.6Z", "#8b9dff", "#8b9dff", 1.2); c.restore() } },
    cap: (k, press) => c => { c.translate(0, press * 1.8); c.fillStyle = "#5d6b67"; rr(c, -10, -8 + 2.4 * (1 - press), 20, 18, 5); c.fill(); c.fillStyle = "#f3f5f4"; rr(c, -10, -10, 20, 18, 5); c.fill(); word(c, k < 0.5 ? "a" : "A", 0, -1.2, 10 + 4.5 * k, "#16201d", { mid: 1, w: 700 }); c.fillStyle = k > 0.6 ? "#32d74b" : "#aeb8b5"; disc(c, 6.4, -6.6, 1.5); c.fill() },
    bubble: (ch, k) => c => { p(c, "M-11 -4A6 6 0 0 1 -5 -10H5A6 6 0 0 1 11 -4V0A6 6 0 0 1 5 6H2.5L6.5 10.5L-2.5 6H-5A6 6 0 0 1 -11 0Z", "#ffa8d8"); c.save(); c.translate(0, -2); c.scale(1, Math.max(0.05, k)); word(c, ch, 0, 0, 12, "#4a1433", { mid: 1, w: 700 }); c.restore() },
    phones: () => c => { line(c, "#5fd4cc", 2.8); c.beginPath(); c.arc(0, 1, 8.6, PI, 0); c.stroke(); c.fillStyle = "#5fd4cc"; rr(c, -11, 0, 5.6, 9.6, 2.6); c.fill(); rr(c, 5.4, 0, 5.6, 9.6, 2.6); c.fill() },
    mouse: (lv, tip) => c => { c.rotate(tip); rr(c, -6.6, -10, 13.2, 20, 6.6); c.fillStyle = level(c, -10, 10, Math.max(0.2, lv), RED, "#4a2c2a"); c.fill(); line(c, "#ffb0a9", 1.8); c.stroke(); c.beginPath(); c.moveTo(0, -6); c.lineTo(0, -2.6); c.stroke() },
    cloud: (t, snow) => c => { p(c, "M-6 3.5A4.6 4.6 0 0 1 -6 -5.6A6.4 6.4 0 0 1 6 -6.4A5 5 0 0 1 6.4 3.5Z", "#e4eef5"); for (var i = 0; i < 3; i++) { var k = (t * 1.3 + i / 3) % 1; if (snow) { c.fillStyle = Qt.rgba(1, 1, 1, Math.sin(PI * k)); disc(c, -5 + 5 * i + Math.sin(6 * k + i), 5.6 + 4.6 * k, 1.5); c.fill(); continue } line(c, rgba("#6db8ff", Math.sin(PI * k)), 2); c.beginPath(); c.moveTo(-5 + 5 * i, 5 + 4 * k); c.lineTo(-5.8 + 5 * i, 7.6 + 4 * k); c.stroke() } },
    wifi: k => c => { c.fillStyle = INK; disc(c, 0, 7, 2.4); c.fill(); for (var i = 0; i < 3; i++) { var q = back(i * 0.25, i * 0.25 + 0.5, k); if (k <= i * 0.25) break; line(c, INK, 2.8); c.beginPath(); c.arc(0, 7, (5.4 + 4.7 * i) * q, -PI * 0.75, -PI * 0.25); c.stroke() } },
    bud: (s) => c => { c.scale(s, 1); c.fillStyle = "#f3f5f4"; disc(c, 0, -3.4, 4.4); c.fill(); rr(c, 0.6, -4, 3.6, 12, 1.8); c.fill(); c.fillStyle = "#7f8c88"; disc(c, -1.6, -3.6, 1.6); c.fill() },
    buds: k => c => { at(c, -5.4 * k, 0, 1, ic.bud(-1), -0.12 * k); at(c, 5.4 * k, 0, 1, ic.bud(1), 0.12 * k) },
    tiles: k => c => { var cs = ["#4aa3ff", "#ff8a4c", "#34c77b"]; for (var i = 0; i < 3; i++) { var q = back(i * 0.3, i * 0.3 + 0.45, k); if (k <= i * 0.3) break; c.save(); c.globalAlpha *= cl(q); c.translate(-4 + 4 * i, 3 - 3 * i - 16 * (1 - q)); c.fillStyle = BODY; rr(c, -8, -8, 16, 16, 5); c.fill(); c.fillStyle = cs[i]; rr(c, -7, -7, 14, 14, 4.2); c.fill(); if (i === 2) { c.fillStyle = "#fff"; rr(c, -3.8, -3, 7.6, 1.8, 0.9); c.fill(); rr(c, -3.8, 0.8, 4.8, 1.8, 0.9); c.fill() } c.restore() } },
    usb: () => c => { c.fillStyle = "#c9d3d0"; rr(c, 3, -4, 8, 8, 1.4); c.fill(); c.fillStyle = "#5d6b67"; c.fillRect(6, -2.4, 2, 1.6); c.fillRect(6, 0.8, 2, 1.6); c.fillStyle = "#ffcf5c"; rr(c, -11, -6, 15, 12, 3.4); c.fill(); c.fillStyle = "#7a5b12"; disc(c, -6.8, 0, 1.6); c.fill() },
    share: t => c => { monitor(c, 0, -1, 21, 14, "#ff6ec7", rgba("#ff6ec7", 0.18)); for (var i = 0; i < 2; i++) { var k = (t * 0.8 + i / 2) % 1; line(c, rgba("#ff9ad8", 1 - k), 1.6); disc(c, 0, -1, 1.5 + 4 * k); c.stroke() } c.fillStyle = "#ff6ec7"; disc(c, 0, -1, 1.7); c.fill() },
    two: k => c => { monitor(c, -2 - 4 * k, -1, 11, 10, "#7fd0ff", BODY); monitor(c, 2 + 4 * k, -1, 11, 10, INK, rgba("#7fd0ff", 0.3)) },
    shield: k => c => { p(c, "M0 -11L9 -7.6V-0.6C9 5.4 5 9.4 0 11.4C-5 9.4 -9 5.4 -9 -0.6V-7.6Z", rgba(GREEN, 0.24), GREEN, 2.2); c.save(); c.scale(0.8, 0.8); tick(c, k, GREEN, 3); c.restore() },
    crack: k => c => { for (var s = -1; s < 2; s += 2) { c.save(); c.translate(s * 1.8 * k, 1.4 * k); c.rotate(s * 0.16 * k); c.fillStyle = s < 0 ? "#ff5a50" : "#e2443b"; c.beginPath(); c.path = s < 0 ? "M-9.5 -6A3.6 3.6 0 0 1 -6 -9.5H1L-2.4 -3.6L2 1.4L-1 9.5H-6A3.6 3.6 0 0 1 -9.5 6Z" : "M1 -9.5H6A3.6 3.6 0 0 1 9.5 -6V6A3.6 3.6 0 0 1 6 9.5H-1L2 1.4L-2.4 -3.6Z"; c.fill(); c.fillStyle = "#fff"; disc(c, s * 5, -1.4, 1.4); c.fill(); c.restore() } },
    file: () => c => { p(c, "M-6.5 -7A2.6 2.6 0 0 1 -4 -9.5H2L6.5 -5V7A2.6 2.6 0 0 1 4 9.5H-4A2.6 2.6 0 0 1 -6.5 7Z", "#ffd27a"); p(c, "M2 -9.5V-5H6.5Z", "#c98f2a") },
    kept: k => c => { c.save(); c.translate(0, -3 - 10 * (1 - k)); c.scale(0.72, 0.72); ic.file()(c); c.restore(); c.fillStyle = BODY; rr(c, -11, 1, 22, 11, 3); c.fill(); c.fillStyle = "#ffb84d"; rr(c, -10.4, 1.6, 20.8, 9.4, 3); c.fill(); c.fillStyle = "#7a4d08"; rr(c, -3.4, 4.4, 6.8, 2, 1); c.fill() },
    drops: (k, t) => c => { var cs = ["#89e6d6", "#ffb38a", "#c9a6ff", "#ffe08a"]; for (var i = 0; i < 4; i++) { var a = PI / 2 * i + 0.8 * t; c.fillStyle = cs[i]; disc(c, 5.6 * k * Math.cos(a), 5.6 * k * Math.sin(a), 4.4); c.fill() } }
}
K.check = (c, col) => { c.save(); c.scale(1.1, 1.1); tick(c, 1, col, 2.8); c.restore() }
K.later = (c, col) => word(c, "+10", 0, 0, 13, col, { mid: 1, w: 700 })
K.folder = (c, col) => p(c, "M-8 -4A2 2 0 0 1 -6 -6H-2L0 -3.6H6A2 2 0 0 1 8 -1.6V4.4A2 2 0 0 1 6 6.4H-6A2 2 0 0 1 -8 4.4Z", col)
K.copy = (c, col) => { line(c, col, 2); rr(c, -2.6, -2.6, 9.6, 9.6, 2.4); c.stroke(); p(c, "M-6 2.6V-4.6A2.4 2.4 0 0 1 -3.6 -7H3.4", null, col, 2) }
K.pen = (c, col) => { p(c, "M-6.4 6.4L-5.2 1.8L3 -6.4L6.4 -3L-1.8 5.2Z", col) }
K.play = (c, col) => p(c, "M-4 -6.4L6.4 0L-4 6.4Z", col, col, 1.6)
K.retry = (c, col) => { line(c, col, 2.6); c.beginPath(); c.arc(0, 0.6, 6.2, -0.4, 1.5 * PI - 0.35); c.stroke(); p(c, "M-3 -9.6L3.4 -6L-2.6 -2Z", col) }
K.eject = (c, col) => { p(c, "M0 -7L7 1H-7Z", col); c.fillStyle = col; rr(c, -7, 3.6, 14, 3, 1.4); c.fill() }
K.phone = (c, col) => handset(c, col, -2.35)
K.down = (c, col) => { line(c, col, 2.8); c.beginPath(); c.moveTo(0, -7); c.lineTo(0, 3.6); c.moveTo(-4.4, -0.6); c.lineTo(0, 3.8); c.lineTo(4.4, -0.6); c.moveTo(-6, 7.6); c.lineTo(6, 7.6); c.stroke() }
K.extend = (c, col) => { line(c, col, 2); rr(c, -9, -5, 8, 10, 2); c.stroke(); c.fillStyle = col; rr(c, 1, -6, 9, 12, 2); c.fill() }
K.mirror = (c, col) => { line(c, col, 2); rr(c, -8, -7, 10, 10, 2); c.stroke(); rr(c, -2, -3, 10, 10, 2); c.fillStyle = col; c.fill() }
function hang(c, x, y, r) { c.save(); c.fillStyle = RED; disc(c, x, y, r); c.fill(); c.translate(x, y - 1); c.scale(r / 19, r / 19); handset(c, "#fff", 0); c.restore() }
function take(c, x, y, r, t) { c.save(); c.fillStyle = "#30d158"; disc(c, x, y, r); c.fill(); c.translate(x, y); c.scale(r / 19, r / 19); handset(c, "#fff", -2.35 + 0.14 * Math.sin(t * 40) * (t * 1.2 % 1 < 0.5 ? 1 : 0)); c.restore() }
// ── not in the drawings: the other face of a thing that was drawn (off, not connected, a speaker, a keyboard, snow) ──
ic.speaker = () => c => { c.fillStyle = "#5fd4cc"; p(c, "M-9.6 -3.4H-5.4L0.4 -8.2V8.2L-5.4 3.4H-9.6Z", "#5fd4cc", "#5fd4cc", 1.6); line(c, "#5fd4cc", 2.4); c.beginPath(); c.arc(1, 0, 5.4, -0.8, 0.8); c.moveTo(1 + 9.4 * Math.cos(-0.8), 9.4 * Math.sin(-0.8)); c.arc(1, 0, 9.4, -0.8, 0.8); c.stroke() }
ic.keyboard = (lv, tip) => c => { c.rotate(tip * 0.4); rr(c, -11, -6.6, 22, 13.2, 3.6); var g = c.createLinearGradient(-11, 0, 11, 0), k = Math.max(0.12, Math.min(0.99, lv)); g.addColorStop(0, RED); g.addColorStop(k, RED); g.addColorStop(k + 0.001, "#4a2c2a"); g.addColorStop(1, "#4a2c2a"); c.fillStyle = g; c.fill(); line(c, "#ffb0a9", 1.8); c.stroke(); c.fillStyle = "#ffb0a9"; for (var i = 0; i < 4; i++) { rr(c, -8 + 4.4 * i, -3.6, 2.4, 2.4, 0.8); c.fill() } rr(c, -5, 1.4, 10, 2.2, 1); c.fill() }
ic.failed = (k, t) => c => { rr(c, -11, -8.5, 22, 17, 4.4); c.fillStyle = rgba(RED, 0.16); c.fill(); line(c, "#ff5a50", 2); c.stroke(); if (k <= 0) return; c.save(); c.scale(k, k); line(c, "#ff5a50", 2.8); c.beginPath(); c.moveTo(-3.6, -3.6); c.lineTo(3.6, 3.6); c.moveTo(3.6, -3.6); c.lineTo(-3.6, 3.6); c.stroke(); c.restore() }
ic.nowifi = k => c => { c.save(); c.globalAlpha *= 0.4; ic.wifi(k)(c); c.restore(); line(c, "#ff7a70", 2.6); c.beginPath(); c.moveTo(-8 , -9); c.lineTo(8, 9); c.stroke() }
ic.weak = () => c => { c.save(); c.globalAlpha *= 0.32; ic.wifi(2)(c); c.restore(); ic.wifi(0.2)(c) }
ic.cable = () => c => { p(c, "M-8 -8H8V3H4V8H-4V3H-8Z", null, INK, 2.4); line(c, INK, 2); c.beginPath(); for (var i = -1; i < 2; i++) { c.moveTo(3.4 * i, -8); c.lineTo(3.4 * i, -4.4) } c.stroke() }
ic.device = kind => c => { kind === "mouse" ? ic.mouse(1, 0)(c) : kind === "keyboard" ? ic.keyboard(0.99, 0)(c) : kind === "phones" ? ic.phones()(c) : kind === "speaker" ? ic.speaker()(c) : ic.tooth()(c) }
ic.tooth = () => c => { line(c, "#7db8ff", 2.4); c.beginPath(); c.moveTo(-5.4, -4.8); c.lineTo(5.2, 5); c.lineTo(0, 9.8); c.lineTo(0, -9.8); c.lineTo(5.2, -5); c.lineTo(-5.4, 4.8); c.stroke() }
ic.unlock = k => c => { c.save(); c.globalAlpha *= 0.55; p(c, "M0 -11L9 -7.6V-0.6C9 5.4 5 9.4 0 11.4C-5 9.4 -9 5.4 -9 -0.6V-7.6Z", null, INK, 2.2); c.restore() }
ic.rec = () => c => I.dot(0.5)(c)
ic.mic = col => c => { c.fillStyle = col; rr(c, -3.8, -10.4, 7.6, 13, 3.8); c.fill(); line(c, col, 2.3); c.beginPath(); c.arc(0, -1.4, 7.2, 0, PI); c.moveTo(0, 5.8); c.lineTo(0, 9.6); c.stroke() }
K.go = (c, col) => { line(c, col, 2.7); c.beginPath(); c.moveTo(-6.5, -5); c.lineTo(-1.5, 0); c.lineTo(-6.5, 5); c.moveTo(1.4, 5.4); c.lineTo(7.4, 5.4); c.stroke() }
K.start = (c, col) => p(c, "M-4 -6.4L6.4 0L-4 6.4Z", col, col, 1.6)
