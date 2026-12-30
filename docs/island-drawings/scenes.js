.import "../../quickshell/qi/yemi/notchbot/bot.js" as B
.import "../../quickshell/qi/yemi/notchsize/size.js" as Z
var INK = "#f3f5f4", DIM = "#a3acaa", BODY = "#16201d", FONT = "Inter";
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
function word(c, s, x, y, px, col, o) { o = o || {}; font(c, px, o.w || 500); c.fillStyle = col; c.textAlign = o.right ? "right" : o.mid ? "center" : "left"; c.fillText(s, x, y + px * 0.05) }
function svg(c, l, col, thin) { c.beginPath(); c.path = l.d; if (l.full) { c.fillStyle = l.tone === "pink" ? "#ff7d95" : col; c.fill() } else { line(c, l.tone === "pink" ? "#ff7d95" : col, thin ? B.THIN : B.LINE); c.stroke() } }
function bot(c, x, y, mood, t, o) {
    o = o || {}; var f = B.face(mood), p = B.pose(f, t), lid = o.lid === undefined ? 1 : o.lid, col = o.col || INK
    c.save(); c.translate(x, y); c.scale((o.s || 1) * 36 / 81, (o.s || 1) * 36 / 81); if (o.a !== undefined) c.globalAlpha *= o.a; c.translate(p.x, p.y); c.rotate((p.turn * Math.PI / 180) + (o.rot || 0))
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
function key(c, k, x, y, r, col, a) { if (k === "join") { c.save(); c.globalAlpha *= a; c.fillStyle = "#34d399"; rr(c, x - 2 * r - 10, y - r * 0.86, 2 * r + 28, 1.72 * r, r); c.fill(); word(c, "Join", x - r + 4, y, 15, "#06231a", { mid: 1, w: 700 }); c.restore(); return }
    at(c, x, y, 1, () => { c.fillStyle = k === "x" || k === "stop" ? rgba("#ff453a", 0.24) : k === "pause" || k === "plus" || k === "lap" ? Qt.rgba(1, 1, 1, 0.13) : rgba(col, 0.24); disc(c, 0, 0, r); c.fill(); at(c, 0, 0, r / 19, () => K[k](c, k === "x" || k === "stop" ? "#ff5a50" : k === "pause" || k === "plus" || k === "lap" ? INK : col)) }, 0, a) }
function clock(s) { s = Math.max(0, Math.floor(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0") }
function ticking(c, val, down, x, y, px, col, o) { var a = clock(val), f = val - Math.floor(val), p = down ? 1 - f : f, was = clock(down ? val + 1 : val - 1); o = Object.assign({ was: was, p: e(0, 0.3, p) }, o || {}); say(c, a, x, y, px, col, o) }
function bars(c, x, y, h, t, col) { for (var i = 0; i < 5; i++) { var k = 0.25 + 0.75 * Math.abs(Math.sin(t * (4 + i * 0.7) + i * 1.3)); c.fillStyle = col; rr(c, x - 4.6 * (5 - i), y - h * k / 2, 3, h * k, 1.5); c.fill() } }

// ── the eleven ──  G: w h notch lx rx bx cy o(open)
var ITEMS = [
{ name: "Clock", note: "every minute the digits roll and the bot looks up; on the hour it opens with the date", col: INK, stay: true,
  left: (c, G, t) => { var p = e(0.75, 1.15, t), q = e(5.2, 5.55, t); say(c, t < 5.2 ? "11:00" : "11:01", G.lx - 12, G.cy, 15.5, INK, { was: t < 5.2 ? "10:59" : "11:00", p: t < 5.2 ? p : q }) }, leftAt: -1, rightAt: 99,
  mood: t => t < 0.6 ? "calm" : t < 1 ? "left" : t < 3.9 ? "happy" : t > 5.1 && t < 5.7 ? "left" : "calm",
  notch: (c, G, t, a) => { word(c, "Wednesday", 24, 58, 16, INK, { w: 600 }); word(c, "30 December", 24, 78, 13, DIM); word(c, "Next: 14:00", G.w - 24, 58, 14, INK, { right: 1 }); word(c, "Design review", G.w - 24, 78, 13, DIM, { right: 1 }) },
  capsule: (c, G, t, a) => { say(c, "11:00", 30, 39, 31, INK, { w: 650 }); word(c, "Wednesday", 142, 30, 15, INK, { w: 600 }); word(c, "30 December", 142, 49, 13, DIM); bot(c, G.w - 48, 39, "happy", t, { s: 1.5 }) } },
{ name: "Timer", big: "calm", note: "the bot winds itself up, becomes the ring and rolls to its place", col: "#ff9f0a", edge: t => (0.58 + 0.006 * t) * e(1.2, 2.1, t),
  icon: t => I.timer(0.58 + 0.006 * t, "#ff9f0a"), right: (c, G, t) => ticking(c, 305.4 - t, true, G.rx, G.cy, 15.5, "#ff9f0a", { right: 1 }), leftAt: 1.15, rightAt: 1.05,
  intro: (c, G, t) => { var w = e(0.3, 0.68, t), r = e(0.7, 1.15, t), x = mix(G.bx, G.lx, r); bot(c, G.bx, G.cy, "whistle", 0, { rot: 6.28 * w, lid: 1 - w, a: 1 - e(0.55, 0.7, t), s: 1 - 0.3 * w }); at(c, x, G.cy, 1, I.timer(0.58 * Math.max(0.01, w), "#ff9f0a"), -r * (G.bx - G.lx) / 12, e(0.25, 0.4, t)) },
  notch: (c, G, t, a) => { key(c, "pause", 41, 66, 19, INK, 1); key(c, "plus", 89, 66, 19, INK, 1); key(c, "x", 137, 66, 19, INK, 1); ticking(c, 305.4 - t, true, G.w - 22, 67, 36, "#ff9f0a", { right: 1 }) },
  capsule: (c, G, t, a) => { key(c, "pause", 39, 39, 22, INK, 1); key(c, "x", G.w - 39, 39, 22, INK, 1); ticking(c, 305.4 - t, true, G.w / 2, 39, 38, "#ff9f0a", { mid: 1 }) } },
{ name: "Stopwatch", big: "curious", note: "a button lands on the bot's head; click, the hand sweeps and it hops over", col: "#40c8e0",
  icon: t => I.watch(2 * Math.PI * (t - 1) / 3, "#40c8e0"), right: (c, G, t) => ticking(c, 67 + t, false, G.rx, G.cy, 15.5, "#40c8e0", { right: 1 }), leftAt: 1.15, rightAt: 1.1,
  intro: (c, G, t) => { var d = back(0.2, 0.42, t), k = e(0.42, 0.48, t) - e(0.5, 0.58, t), h = e(0.68, 1.15, t), x = mix(G.bx, G.lx, h), y = G.cy - 26 * h * (1 - h); bot(c, G.bx, G.cy + 1.5 * k, k > 0.1 ? "ouch" : "curious", 0, { a: 1 - e(0.5, 0.62, t), s: 1 - 0.12 * k }); c.fillStyle = "#40c8e0"; if (t < 0.55) { c.save(); c.globalAlpha *= e(0.2, 0.28, t); rr(c, G.bx - 2.2, mix(-8, G.cy - 13.5, d) + 2 * k, 4.4, 4, 1.4); c.fill(); c.restore() } at(c, x, y, 1, I.watch(2 * Math.PI * h, "#40c8e0", k), 0, e(0.48, 0.6, t)) },
  notch: (c, G, t, a) => { key(c, "pause", 41, 66, 19, INK, 1); key(c, "lap", 89, 66, 19, INK, 1); word(c, "Lap 2", 124, 58, 14, INK, { w: 600 }); word(c, clock(24 + t), 124, 76, 13, DIM); say(c, clock(67 + t) + "." + Math.floor((t % 1) * 10), G.w - 22, 67, 34, "#40c8e0", { right: 1 }) },
  capsule: (c, G, t, a) => { key(c, "lap", 39, 39, 22, INK, 1); key(c, "pause", G.w - 39, 39, 22, INK, 1); say(c, clock(67 + t) + "." + Math.floor((t % 1) * 10), G.w / 2, 39, 34, "#40c8e0", { mid: 1 }) } },
{ name: "Pomodoro", big: "cool", note: "a tomato drops in and bounces, the bot ducks; it empties as you work", col: "#ff6b57", edge: t => (0.62 + 0.006 * t) * e(1.2, 2.1, t),
  icon: t => I.tomato(0.38 - 0.006 * t, 1), right: (c, G, t) => ticking(c, 930.4 - t, true, G.rx, G.cy, 15.5, "#ff8675", { right: 1 }), leftAt: 1.15, rightAt: 0.95,
  intro: (c, G, t) => { var f = cl((t - 0.3) / 0.28), y = mix(-16, G.cy, f * f), b = t > 0.58 ? Math.abs(Math.sin((t - 0.58) * Math.PI / 0.24)) * 6 * Math.max(0, 1 - (t - 0.58) / 0.5) : 0, q = e(0.55, 0.6, t) - e(0.6, 0.72, t); c.save(); c.translate(G.lx, y - b + 11); c.scale(1 + 0.25 * q, 1 - 0.28 * q); c.translate(0, -11); I.tomato(0.38, back(0.7, 1, t))(c); c.restore(); bot(c, G.bx, G.cy + 30 * e(0.62, 0.9, t), t < 0.58 ? "left" : "ouch", 0) },
  notch: (c, G, t, a) => { key(c, "pause", 41, 66, 19, INK, 1); key(c, "skip", 89, 66, 19, "#ff8675", 1); word(c, "Focus", 124, 57, 15, INK, { w: 600 }); for (var i = 0; i < 4; i++) { c.fillStyle = i < 2 ? "#ff6b57" : rgba("#ff6b57", 0.28); disc(c, 129 + 14 * i, 77, 4); c.fill() } ticking(c, 930.4 - t, true, G.w - 22, 67, 36, "#ff8675", { right: 1 }) },
  capsule: (c, G, t, a) => { key(c, "pause", 39, 39, 22, INK, 1); key(c, "skip", G.w - 39, 39, 22, "#ff8675", 1); ticking(c, 930.4 - t, true, G.w / 2, 33, 32, "#ff8675", { mid: 1 }); for (var i = 0; i < 4; i++) { c.fillStyle = i < 2 ? "#ff6b57" : rgba("#ff6b57", 0.28); disc(c, G.w / 2 - 21 + 14 * i, 60, 4); c.fill() } } },
{ name: "Meeting soon", note: "the calendar page turns down in front of the bot; purple before, green once it starts", col: "#c084fc", tone: t => blend("#c084fc", "#34d399", e(4.9, 5.3, t)),
  icon: t => c => { var k = e(4.9, 5.2, t); if (k < 0.5) at(c, 0, 0, 1 - 2 * k, I.page("#c084fc", "30")); else at(c, 0, 0, 2 * k - 1, I.camera("#34d399")) }, right: (c, G, t) => word(c, t < 5.05 ? "4m" : "Now", G.rx, G.cy, 15.5, blend("#c084fc", "#34d399", e(4.9, 5.3, t)), { right: 1, w: 650 }), leftAt: 1.15, rightAt: 1.1,
  intro: (c, G, t) => { var d = e(0.25, 0.6, t), m = e(0.7, 1.15, t); bot(c, G.bx, G.cy, "curious", 0, { a: 1 - e(0.52, 0.6, t) }); if (d > 0.01) { c.save(); c.translate(mix(G.bx, G.lx, m), G.cy - 10); c.scale(1, Math.sin(d * Math.PI / 2)); c.translate(0, 10); I.page("#c084fc", d < 0.6 ? "" : "30")(c); c.restore() } },
  notch: (c, G, t, a) => { word(c, "Design review", 24, 58, 17, INK, { w: 600 }); word(c, "Google Meet, in 4 min", 24, 78, 13, DIM); key(c, "join", G.w - 40, 67, 19, INK, 1) },
  capsule: (c, G, t, a) => { at(c, 42, 39, 1.75, I.page("#c084fc", "30")); word(c, "Design review", 76, 30, 16, INK, { w: 600 }); word(c, "Google Meet, 4 min", 76, 49, 13, DIM); key(c, "join", G.w - 48, 39, 20, INK, 1) } },
{ name: "Screen recording", big: "calm", note: "one eye closes, the other turns red and rolls over as the red dot", col: "#ff453a",
  icon: t => I.dot(0.5 + 0.5 * Math.sin(t * 4)), right: (c, G, t) => ticking(c, 41 + t, false, G.rx, G.cy, 15.5, "#ff6a60", { right: 1 }), leftAt: 1.15, rightAt: 1.05, word: "REC",
  intro: (c, G, t) => { var k = e(0.3, 0.5, t), g = e(0.45, 0.7, t), m = e(0.72, 1.15, t), ex = G.bx - 5; if (t < 0.72) bot(c, G.bx, G.cy, "calm", -1, { hide: k > 0.05 ? 0 : -1, a: 1 - e(0.5, 0.68, t), lid: 1 - k * 0.9 }); if (k > 0.05) { var x = mix(ex, G.lx, m); if (m > 0 && m < 1) { var gr = c.createLinearGradient(x, 0, Math.min(ex, x + 70), 0); gr.addColorStop(0, "rgba(255,69,58,0.55)"); gr.addColorStop(1, "rgba(255,69,58,0)"); c.fillStyle = gr; c.fillRect(x, G.cy - 4, Math.min(ex, x + 70) - x, 8) } at(c, x, mix(G.cy - 2, G.cy, g), mix(0.45, 1, g), () => { c.fillStyle = blend("#f3f5f4", "#ff453a", k); disc(c, 0, 0, 6); c.fill() }) } },
  notch: (c, G, t, a) => { key(c, "pause", 41, 66, 19, INK, 1); key(c, "stop", 89, 66, 19, INK, 1); word(c, "Whole screen", 124, 58, 14, INK, { w: 600 }); word(c, "with sound", 124, 76, 13, DIM); ticking(c, 41 + t, false, G.w - 22, 67, 36, "#ff6a60", { right: 1 }) },
  capsule: (c, G, t, a) => { key(c, "pause", 39, 39, 22, INK, 1); key(c, "stop", G.w - 39, 39, 22, INK, 1); ticking(c, 41 + t, false, G.w / 2, 39, 38, "#ff6a60", { mid: 1 }) } },
{ name: "Camera and mic", note: "the bot's eyes join into a lens that opens; its voice becomes the bars", col: "#32d74b",
  icon: t => I.lens(0.8 + 0.2 * Math.sin(t * 2), "#32d74b"), right: (c, G, t) => bars(c, G.rx, G.cy, 15, t, "#32d74b"), leftAt: 1.15, rightAt: 0.98,
  intro: (c, G, t) => { var k = e(0.25, 0.5, t), m = e(0.62, 1.05, t); if (t < 0.55) { c.fillStyle = INK; for (var s = -1; s < 2; s += 2) { disc(c, G.bx + s * 4.9 * (1 - k), G.cy - 2 * (1 - k), 2.6 + 1.5 * k); c.fill() } } at(c, mix(G.bx, G.lx, m), G.cy, 0.5 + 0.5 * e(0.45, 0.65, t), I.lens(e(0.95, 1.15, t), "#32d74b"), 0, e(0.44, 0.54, t)) },
  notch: (c, G, t, a) => { word(c, "Zoom", 24, 58, 17, INK, { w: 600 }); word(c, "uses the camera and the mic", 24, 78, 13, DIM); key(c, "mute", G.w - 41, 66, 19, "#32d74b", 1) },
  capsule: (c, G, t, a) => { at(c, 42, 39, 1.8, I.lens(0.9, "#32d74b")); word(c, "Zoom", 78, 30, 16, INK, { w: 600 }); word(c, "Camera and mic", 78, 49, 13, DIM); bars(c, G.w - 74, 39, 22, t, "#32d74b"); key(c, "mute", G.w - 39, 39, 22, "#32d74b", 1) } },
{ name: "Downloads and copies", note: "the bot blows the file over in pieces; they land in the tray", col: "#4aa3ff",
  icon: t => c => { I.tray("#4aa3ff")(c); for (var i = 0; i < 3; i++) { var k = (t * 0.9 + i / 3) % 1; c.fillStyle = rgba("#4aa3ff", Math.min(1, 4 * k, 4 * (1 - k))); rr(c, [-4.5, 1.5, -1][i] - 0.5, -12 + 17 * k * k, 4, 4, 1.2); c.fill() } }, right: (c, G, t) => say(c, Math.round(58 + 3 * t) + "%", G.rx, G.cy, 15.5, "#4aa3ff", { right: 1 }), leftAt: 0.2, rightAt: 1.1,
  intro: (c, G, t) => { bot(c, G.bx, G.cy, "kiss", 0, { a: 1 - e(0.95, 1.1, t), s: 1 + 0.12 * (e(0.2, 0.35, t) - e(0.35, 0.5, t)) }); for (var i = 0; i < 9; i++) { var k = cl((t - 0.34 - i * 0.045) / 0.42); if (k <= 0 || k >= 1) continue; c.fillStyle = rgba("#4aa3ff", Math.min(1, 6 * k)); var x = mix(G.bx - 9, G.lx, k), y = mix(G.cy + 3, G.cy + 4, k) - (16 + 5 * Math.sin(i * 2)) * k * (1 - k); rr(c, x - 2, y - 2, 4, 4, 1.2); c.fill() } },
  notch: (c, G, t, a) => { word(c, "holiday-video.mp4", 24, 55, 15, INK, { w: 600 }); word(c, "1.2 of 1.9 GB, 3 min", G.w - 76, 55, 13, DIM, { right: 1 }); progress(c, 24, 78, G.w - 100, (58 + 3 * t) / 100, "#4aa3ff"); key(c, "x", G.w - 41, 66, 19, INK, 1) },
  capsule: (c, G, t, a) => { at(c, 42, 38, 1.5, ITEMS[7].icon(t)); word(c, "holiday-video.mp4", 76, 28, 15, INK, { w: 600 }); progress(c, 78, 52, G.w - 156, (58 + 3 * t) / 100, "#4aa3ff"); key(c, "x", G.w - 39, 39, 22, INK, 1) } },
{ name: "Do Not Disturb", note: "the moon comes up, the bot falls asleep and stays asleep; held back messages are counted", col: "#8b83ff", stay: true,
  icon: t => c => { at(c, 0, 26 * (1 - back(0.35, 0.85, t)), 0.95, I.moon("#a29bff"), -0.1); for (var i = 0; i < 3; i++) { var k = back(0.8 + 0.1 * i, 1.05 + 0.1 * i, t) * (0.75 + 0.25 * Math.sin(t * 3 + i * 2)); c.fillStyle = "#e6e3ff"; disc(c, [6, 10, 3][i], [-7, -1, -2][i], Math.max(0, [1.5, 1.2, 0.9][i] * k)); c.fill() } }, leftAt: 0.3, pop: false, rightAt: 99, mood: t => t < 0.55 ? "calm" : "sleepy", zz: true, word: "3",
  notch: (c, G, t, a) => { word(c, "Do Not Disturb", 24, 58, 17, INK, { w: 600 }); word(c, "3 held back, until 14:00", 24, 78, 13, DIM); key(c, "off", G.w - 41, 66, 19, "#a29bff", 1) },
  capsule: (c, G, t, a) => { at(c, 42, 39, 1.6, I.moon("#a29bff"), -0.1); word(c, "Do Not Disturb", 76, 30, 16, INK, { w: 600 }); word(c, "3 held back, until 14:00", 76, 49, 13, DIM); key(c, "off", G.w - 39, 39, 22, "#a29bff", 1) } },
{ name: "Stay awake", note: "a coffee slides in, the sleepy bot is wide awake; the cup empties with the time", col: "#e2a46c",
  icon: t => c => I.cup(0.8 - 0.05 * t, t, "#c98247")(c), right: (c, G, t) => word(c, "42m", G.rx, G.cy, 15.5, "#e9b684", { right: 1, w: 650 }), leftAt: 1.15, rightAt: 1.5,
  intro: (c, G, t) => { var m = back(0.3, 0.75, t), j = t > 0.75 && t < 1.05 ? Math.sin((t - 0.75) * 60) * 1.2 : 0; at(c, mix(-20, G.lx, m), G.cy, 1, I.cup(0.8, t, "#c98247"), -0.3 * (e(0.3, 0.45, t) - e(0.5, 0.75, t)), e(0.3, 0.36, t)); bot(c, G.bx + j, G.cy, t < 0.75 ? "sleepy" : "uneasy", 0, { a: 1 - e(1.05, 1.15, t), s: 1 + 0.15 * (e(0.75, 0.8, t) - e(0.8, 1, t)) }) },
  notch: (c, G, t, a) => { word(c, "Staying awake", 24, 58, 17, INK, { w: 600 }); word(c, "until 11:42", 24, 78, 13, DIM); key(c, "off", G.w - 41, 66, 19, "#e9b684", 1) },
  capsule: (c, G, t, a) => { at(c, 44, 42, 1.6, I.cup(0.7, t, "#c98247")); word(c, "Staying awake", 78, 30, 16, INK, { w: 600 }); word(c, "until 11:42", 78, 49, 13, DIM); key(c, "off", G.w - 39, 39, 22, "#e9b684", 1) } },
{ name: "Running hot", big: "ouch", note: "the bot turns red and sweats, a flame catches at the left; sparks rise while it is hot", col: "#ff6a2b", sparks: true,
  icon: t => I.flame(t), right: (c, G, t) => say(c, "92°", G.rx, G.cy, 15.5, "#ff7a45", { right: 1 }), leftAt: 1.15, rightAt: 1.2,
  intro: (c, G, t) => { var k = e(0.25, 0.7, t); bot(c, G.bx + (k > 0.3 ? Math.sin(t * 50) * 0.7 : 0), G.cy, t < 0.45 ? "calm" : "dizzy", 0, { col: blend("#f3f5f4", "#ff5a36", k), a: 1 - e(1, 1.12, t) }); var d = cl((t - 0.5) / 0.5); if (d > 0 && d < 1) { c.fillStyle = Qt.rgba(0.45, 0.83, 0.99, 1 - d * d); disc(c, G.bx + 13, G.cy - 6 + 14 * d * d, 1.9); c.fill() } at(c, G.lx, G.cy + 11, Math.max(0.01, back(0.6, 1.05, t)), cc => { cc.translate(0, -11); I.flame(t)(cc) }) },
  notch: (c, G, t, a) => { word(c, "Running hot", 24, 58, 17, INK, { w: 600 }); word(c, "The fan is at 4200 rpm", 24, 78, 13, DIM); say(c, "92°", G.w - 22, 67, 36, "#ff7a45", { right: 1 }) },
  capsule: (c, G, t, a) => { at(c, 42, 39, 1.7, I.flame(t)); word(c, "Running hot", 78, 30, 16, INK, { w: 600 }); word(c, "Fan 4200 rpm", 78, 49, 13, DIM); say(c, "92°", G.w - 34, 39, 34, "#ff7a45", { right: 1 }) } }
];
function progress(c, x, y, w, p, col) { c.fillStyle = Qt.rgba(1, 1, 1, 0.14); rr(c, x, y - 3, w, 6, 3); c.fill(); c.fillStyle = col; rr(c, x, y - 3, w * p, 6, 3); c.fill(); c.fillStyle = rgba(col, 0.35); disc(c, x + w * p, y, 9); c.fill(); c.fillStyle = "#ffffff"; disc(c, x + w * p, y, 4.6); c.fill() }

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
// one picture: the notch above, the capsule below
function draw(c, W, H, i, t, count) {
    var it = ITEMS[i], g = c.createLinearGradient(0, 0, W, H); g.addColorStop(0, "#5f8d86"); g.addColorStop(0.5, "#a9b89c"); g.addColorStop(1, "#4d6f7a"); c.fillStyle = g; c.fillRect(0, 0, W, H)
    c.fillStyle = "rgba(0,0,0,0.55)"; c.fillRect(0, 288, W, 14); c.fillStyle = "#0c1110"; c.fillRect(0, 290, W, 10)
    island(c, it, true, t, W / 2, 0, 2.3); island(c, it, false, t, W / 2, 300 + 20, 2.3)
    c.fillStyle = "#0c1110"; c.fillRect(0, 540, W, H - 540); word(c, (i + 1) + "  " + it.name, 40, 575, 30, "#ffffff", { w: 700 }); word(c, it.note, 40, 612, 20, "#b9c4c1")
}
// a sheet: every one small and open, one shape
function sheet(c, W, H, notch, from, to) {
    c.fillStyle = "#87a39b"; c.fillRect(0, 0, W, H); var k = 1.35, rowH = notch ? 172 : 146
    for (var i = from; i < to; i++) { var y = (i - from) * rowH; c.fillStyle = (i - from) % 2 ? "#7f9b94" : "#8fa9a1"; c.fillRect(0, y, W, rowH); word(c, (i + 1) + "  " + ITEMS[i].name, 24, y + rowH - 20, 20, "#0c1110", { w: 700 }); island(c, ITEMS[i], notch, 5.0 - (i === 4 ? 0.3 : 0), 280, y + (notch ? 0 : 14), k); island(c, ITEMS[i], notch, 3, 850, y + (notch ? 0 : 14), k) } }
