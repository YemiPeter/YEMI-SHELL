.import "scenes.js" as A
.import "../../quickshell/qi/yemi/notchbot/bot.js" as B
.import "../../quickshell/qi/yemi/notchsize/size.js" as Z
var INK = A.INK, DIM = A.DIM, e = A.e, back = A.back, mix = A.mix, at = A.at, cl = A.cl, line = A.line, disc = A.disc, rr = A.rr, word = A.word, say = A.say, key = A.key, bot = A.bot, rgba = A.rgba, blend = A.blend, PI = Math.PI
var GREEN = "#34d399", RED = "#ff5a50", BLUE = "#4aa3ff", ORANGE = "#ff9f0a"
function p(c, d, fill, col, w) { c.beginPath(); c.path = d; if (fill) { c.fillStyle = fill; c.fill() } if (col) { line(c, col, w || 2.2); c.stroke() } }
function tick(c, k, col, w) { if (k <= 0) return; var a = Math.min(1, k / 0.35), b = cl((k - 0.35) / 0.65); line(c, col, w || 2.8); c.beginPath(); c.moveTo(-5, 0.4); c.lineTo(mix(-5, -1.4, a), mix(0.4, 4, a)); if (b > 0) c.lineTo(mix(-1.4, 5.6, b), mix(4, -4.4, b)); c.stroke() }
function handset(c, col, rot) { c.save(); c.rotate(rot); line(c, col, 4.4); c.beginPath(); c.moveTo(-7, 2); c.quadraticCurveTo(0, -5.5, 7, 2); c.stroke(); c.fillStyle = col; rr(c, -9.6, 0.5, 5.6, 6, 2); c.fill(); rr(c, 4, 0.5, 5.6, 6, 2); c.fill(); c.restore() }
function leaf(c, x, y, col, edge) { c.fillStyle = col; rr(c, x - 6, y - 8, 12, 16, 3); c.fill(); if (edge) { line(c, edge, 1.6); c.stroke() } }
function monitor(c, x, y, w, h, col, fill) { rr(c, x - w / 2, y - h / 2, w, h, 2.4); if (fill) { c.fillStyle = fill; c.fill() } line(c, col, 2); c.stroke(); c.beginPath(); c.moveTo(x - 3, y + h / 2 + 3.4); c.lineTo(x + 3, y + h / 2 + 3.4); c.stroke() }
var ic = {
    alarm: (t, sh) => c => { c.rotate(Math.sin(t * 42) * 0.16 * sh); c.fillStyle = "#ffd60a"; for (var s = -1; s < 2; s += 2) { c.save(); c.translate(s * 7, -7.6); c.rotate(s * 0.7); c.beginPath(); c.arc(0, 0, 3.8, PI, 0); c.closePath(); c.fill(); c.restore(); line(c, "#ffd60a", 2.2); c.beginPath(); c.moveTo(s * 5.4, 8.4); c.lineTo(s * 7.4, 11); c.stroke() } line(c, "#ffd60a", 2.6); disc(c, 0, 1, 8.6); c.stroke(); line(c, INK, 2.1); c.beginPath(); c.moveTo(0, -4); c.lineTo(0, 1); c.lineTo(3.4, 3); c.stroke() },
    note: k => c => { p(c, "M-9 -6A3 3 0 0 1 -6 -9H6A3 3 0 0 1 9 -6V3L3 9H-6A3 3 0 0 1 -9 6Z", "#7ee8c4"); p(c, "M9 3H5A2 2 0 0 0 3 5V9Z", "#3fae8b"); c.save(); c.scale(0.8, 0.8); c.translate(-0.8, -0.6); tick(c, k, "#0e3a2c", 2.8); c.restore() },
    avatar: () => c => { var g = c.createLinearGradient(0, -11, 0, 11); g.addColorStop(0, "#ffb38a"); g.addColorStop(1, "#e0607e"); c.fillStyle = g; disc(c, 0, 0, 11); c.fill(); word(c, "A", 0, 0, 12.5, "#fff", { mid: 1, w: 700 }) },
    shot: play => c => { c.fillStyle = "#f3f5f4"; rr(c, -11, -8.5, 22, 17, 4); c.fill(); var g = c.createLinearGradient(0, -7, 0, 7); g.addColorStop(0, play ? "#ff8a80" : "#7fc4ff"); g.addColorStop(1, play ? "#c2314a" : "#c9e9ff"); c.fillStyle = g; rr(c, -9.4, -6.9, 18.8, 13.8, 2.8); c.fill(); if (play) p(c, "M-2.6 -4L4.4 0L-2.6 4Z", "#fff"); else { c.fillStyle = "#ffe08a"; disc(c, 4.4, -3, 2); c.fill(); p(c, "M-8.8 6.8L-3 -1L1 4L3.4 1.4L8.8 6.8Z", "#3f8f6b") } },
    sheets: k => c => { leaf(c, 3 * k, 1.8 * k, "#8d9b97"); leaf(c, -3 * k, -1.8 * k, INK, A.BODY); line(c, "#9aa8a4", 1.6); c.beginPath(); for (var i = 0; i < 3; i++) { c.moveTo(-3 * k - 3, -1.8 * k - 3.6 + 3.6 * i); c.lineTo(-3 * k + (i === 2 ? 0.6 : 3), -1.8 * k - 3.6 + 3.6 * i) } c.stroke() },
    got: (k, col) => c => { A.I.tray(col)(c); c.save(); c.translate(0, -2.4); tick(c, k, col, 3); c.restore() },
    term: (k, t) => c => { var col = blend("#c9d3d0", GREEN, cl(k * 2)); rr(c, -11, -8.5, 22, 17, 4.4); c.fillStyle = rgba(col, 0.16); c.fill(); line(c, col, 2); c.stroke(); if (k <= 0) { line(c, INK, 2.2); c.beginPath(); c.moveTo(-6.4, -3.6); c.lineTo(-2.6, 0); c.lineTo(-6.4, 3.6); c.stroke(); if (t * 2.4 % 1 < 0.6) { c.beginPath(); c.moveTo(1, 3.6); c.lineTo(6, 3.6); c.stroke() } } else { c.save(); c.scale(0.82, 0.82); tick(c, k, GREEN, 3); c.restore() } },
    printer: t => c => { var k = t * 0.55 % 1; c.fillStyle = "#f3f5f4"; rr(c, -6, 1, 12, 3 + 7.5 * k, 1.4); c.fill(); line(c, "#9aa8a4", 1.4); for (var i = 0; i < 2; i++) if (k > 0.35 + 0.35 * i) { c.beginPath(); c.moveTo(-3.4, 4.6 + 3 * i); c.lineTo(3.4, 4.6 + 3 * i); c.stroke() } c.fillStyle = "#cfd8d5"; rr(c, -6, -10.5, 12, 6, 1.6); c.fill(); c.fillStyle = "#b9a5ff"; rr(c, -10.5, -6, 21, 8.4, 3); c.fill(); c.fillStyle = "#4b3d86"; disc(c, 6.6, -2, 1.3); c.fill() },
    turn: a => c => { c.rotate(a); for (var i = 0; i < 2; i++) { c.save(); c.rotate(PI * i); line(c, "#8b9dff", 2.8); c.beginPath(); c.arc(0, 0, 8.6, 0.25, PI - 0.45); c.stroke(); p(c, "M-11.8 5L-9.4 -0.6L-4.8 3.6Z", "#8b9dff", "#8b9dff", 1.2); c.restore() } },
    cap: (k, press) => c => { c.translate(0, press * 1.8); c.fillStyle = "#5d6b67"; rr(c, -10, -8 + 2.4 * (1 - press), 20, 18, 5); c.fill(); c.fillStyle = "#f3f5f4"; rr(c, -10, -10, 20, 18, 5); c.fill(); word(c, k < 0.5 ? "a" : "A", 0, -1.2, 10 + 4.5 * k, "#16201d", { mid: 1, w: 700 }); c.fillStyle = k > 0.6 ? "#32d74b" : "#aeb8b5"; disc(c, 6.4, -6.6, 1.5); c.fill() },
    bubble: (ch, k) => c => { p(c, "M-11 -4A6 6 0 0 1 -5 -10H5A6 6 0 0 1 11 -4V0A6 6 0 0 1 5 6H2.5L6.5 10.5L-2.5 6H-5A6 6 0 0 1 -11 0Z", "#ffa8d8"); c.save(); c.translate(0, -2); c.scale(1, Math.max(0.05, k)); word(c, ch, 0, 0, 12, "#4a1433", { mid: 1, w: 700 }); c.restore() },
    phones: () => c => { line(c, "#5fd4cc", 2.8); c.beginPath(); c.arc(0, 1, 8.6, PI, 0); c.stroke(); c.fillStyle = "#5fd4cc"; rr(c, -11, 0, 5.6, 9.6, 2.6); c.fill(); rr(c, 5.4, 0, 5.6, 9.6, 2.6); c.fill() },
    mouse: (lv, tip) => c => { c.rotate(tip); rr(c, -6.6, -10, 13.2, 20, 6.6); c.fillStyle = A.level(c, -10, 10, Math.max(0.2, lv), RED, "#4a2c2a"); c.fill(); line(c, "#ffb0a9", 1.8); c.stroke(); c.beginPath(); c.moveTo(0, -6); c.lineTo(0, -2.6); c.stroke() },
    cloud: t => c => { p(c, "M-6 3.5A4.6 4.6 0 0 1 -6 -5.6A6.4 6.4 0 0 1 6 -6.4A5 5 0 0 1 6.4 3.5Z", "#e4eef5"); for (var i = 0; i < 3; i++) { var k = (t * 1.3 + i / 3) % 1; line(c, rgba("#6db8ff", Math.sin(PI * k)), 2); c.beginPath(); c.moveTo(-5 + 5 * i, 5 + 4 * k); c.lineTo(-5.8 + 5 * i, 7.6 + 4 * k); c.stroke() } },
    wifi: k => c => { c.fillStyle = INK; disc(c, 0, 7, 2.4); c.fill(); for (var i = 0; i < 3; i++) { var q = back(i * 0.25, i * 0.25 + 0.5, k); if (k <= i * 0.25) break; line(c, INK, 2.8); c.beginPath(); c.arc(0, 7, (5.4 + 4.7 * i) * q, -PI * 0.75, -PI * 0.25); c.stroke() } },
    bud: (s) => c => { c.scale(s, 1); c.fillStyle = "#f3f5f4"; disc(c, 0, -3.4, 4.4); c.fill(); rr(c, 0.6, -4, 3.6, 12, 1.8); c.fill(); c.fillStyle = "#7f8c88"; disc(c, -1.6, -3.6, 1.6); c.fill() },
    buds: k => c => { at(c, -5.4 * k, 0, 1, ic.bud(-1), -0.12 * k); at(c, 5.4 * k, 0, 1, ic.bud(1), 0.12 * k) },
    tiles: k => c => { var cs = ["#4aa3ff", "#ff8a4c", "#34c77b"]; for (var i = 0; i < 3; i++) { var q = back(i * 0.3, i * 0.3 + 0.45, k); if (k <= i * 0.3) break; c.save(); c.globalAlpha *= cl(q); c.translate(-4 + 4 * i, 3 - 3 * i - 16 * (1 - q)); c.fillStyle = A.BODY; rr(c, -8, -8, 16, 16, 5); c.fill(); c.fillStyle = cs[i]; rr(c, -7, -7, 14, 14, 4.2); c.fill(); if (i === 2) { c.fillStyle = "#fff"; rr(c, -3.8, -3, 7.6, 1.8, 0.9); c.fill(); rr(c, -3.8, 0.8, 4.8, 1.8, 0.9); c.fill() } c.restore() } },
    usb: () => c => { c.fillStyle = "#c9d3d0"; rr(c, 3, -4, 8, 8, 1.4); c.fill(); c.fillStyle = "#5d6b67"; c.fillRect(6, -2.4, 2, 1.6); c.fillRect(6, 0.8, 2, 1.6); c.fillStyle = "#ffcf5c"; rr(c, -11, -6, 15, 12, 3.4); c.fill(); c.fillStyle = "#7a5b12"; disc(c, -6.8, 0, 1.6); c.fill() },
    share: t => c => { monitor(c, 0, -1, 21, 14, "#ff6ec7", rgba("#ff6ec7", 0.18)); for (var i = 0; i < 2; i++) { var k = (t * 0.8 + i / 2) % 1; line(c, rgba("#ff9ad8", 1 - k), 1.6); disc(c, 0, -1, 1.5 + 4 * k); c.stroke() } c.fillStyle = "#ff6ec7"; disc(c, 0, -1, 1.7); c.fill() },
    two: k => c => { monitor(c, -2 - 4 * k, -1, 11, 10, "#7fd0ff", A.BODY); monitor(c, 2 + 4 * k, -1, 11, 10, INK, rgba("#7fd0ff", 0.3)) },
    shield: k => c => { p(c, "M0 -11L9 -7.6V-0.6C9 5.4 5 9.4 0 11.4C-5 9.4 -9 5.4 -9 -0.6V-7.6Z", rgba(GREEN, 0.24), GREEN, 2.2); c.save(); c.scale(0.8, 0.8); tick(c, k, GREEN, 3); c.restore() },
    crack: k => c => { for (var s = -1; s < 2; s += 2) { c.save(); c.translate(s * 1.8 * k, 1.4 * k); c.rotate(s * 0.16 * k); c.fillStyle = s < 0 ? "#ff5a50" : "#e2443b"; c.beginPath(); c.path = s < 0 ? "M-9.5 -6A3.6 3.6 0 0 1 -6 -9.5H1L-2.4 -3.6L2 1.4L-1 9.5H-6A3.6 3.6 0 0 1 -9.5 6Z" : "M1 -9.5H6A3.6 3.6 0 0 1 9.5 -6V6A3.6 3.6 0 0 1 6 9.5H-1L2 1.4L-2.4 -3.6Z"; c.fill(); c.fillStyle = "#fff"; disc(c, s * 5, -1.4, 1.4); c.fill(); c.restore() } },
    file: () => c => { p(c, "M-6.5 -7A2.6 2.6 0 0 1 -4 -9.5H2L6.5 -5V7A2.6 2.6 0 0 1 4 9.5H-4A2.6 2.6 0 0 1 -6.5 7Z", "#ffd27a"); p(c, "M2 -9.5V-5H6.5Z", "#c98f2a") },
    kept: k => c => { c.save(); c.translate(0, -3 - 10 * (1 - k)); c.scale(0.72, 0.72); ic.file()(c); c.restore(); c.fillStyle = A.BODY; rr(c, -11, 1, 22, 11, 3); c.fill(); c.fillStyle = "#ffb84d"; rr(c, -10.4, 1.6, 20.8, 9.4, 3); c.fill(); c.fillStyle = "#7a4d08"; rr(c, -3.4, 4.4, 6.8, 2, 1); c.fill() },
    drops: (k, t) => c => { var cs = ["#89e6d6", "#ffb38a", "#c9a6ff", "#ffe08a"]; for (var i = 0; i < 4; i++) { var a = PI / 2 * i + 0.8 * t; c.fillStyle = cs[i]; disc(c, 5.6 * k * Math.cos(a), 5.6 * k * Math.sin(a), 4.4); c.fill() } }
}
var W = c => { return c }
A.K.check = (c, col) => { c.save(); c.scale(1.1, 1.1); tick(c, 1, col, 2.8); c.restore() }
A.K.later = (c, col) => word(c, "+10", 0, 0, 13, col, { mid: 1, w: 700 })
A.K.folder = (c, col) => p(c, "M-8 -4A2 2 0 0 1 -6 -6H-2L0 -3.6H6A2 2 0 0 1 8 -1.6V4.4A2 2 0 0 1 6 6.4H-6A2 2 0 0 1 -8 4.4Z", col)
A.K.copy = (c, col) => { line(c, col, 2); rr(c, -2.6, -2.6, 9.6, 9.6, 2.4); c.stroke(); p(c, "M-6 2.6V-4.6A2.4 2.4 0 0 1 -3.6 -7H3.4", null, col, 2) }
A.K.pen = (c, col) => { p(c, "M-6.4 6.4L-5.2 1.8L3 -6.4L6.4 -3L-1.8 5.2Z", col) }
A.K.play = (c, col) => p(c, "M-4 -6.4L6.4 0L-4 6.4Z", col, col, 1.6)
A.K.retry = (c, col) => { line(c, col, 2.6); c.beginPath(); c.arc(0, 0.6, 6.2, -0.4, 1.5 * PI - 0.35); c.stroke(); p(c, "M-3 -9.6L3.4 -6L-2.6 -2Z", col) }
A.K.eject = (c, col) => { p(c, "M0 -7L7 1H-7Z", col); c.fillStyle = col; rr(c, -7, 3.6, 14, 3, 1.4); c.fill() }
A.K.phone = (c, col) => handset(c, col, -2.35)
A.K.down = (c, col) => { line(c, col, 2.8); c.beginPath(); c.moveTo(0, -7); c.lineTo(0, 3.6); c.moveTo(-4.4, -0.6); c.lineTo(0, 3.8); c.lineTo(4.4, -0.6); c.moveTo(-6, 7.6); c.lineTo(6, 7.6); c.stroke() }
A.K.extend = (c, col) => { line(c, col, 2); rr(c, -9, -5, 8, 10, 2); c.stroke(); c.fillStyle = col; rr(c, 1, -6, 9, 12, 2); c.fill() }
A.K.mirror = (c, col) => { line(c, col, 2); rr(c, -8, -7, 10, 10, 2); c.stroke(); rr(c, -2, -3, 10, 10, 2); c.fillStyle = col; c.fill() }
function hang(c, x, y, r) { c.save(); c.fillStyle = RED; disc(c, x, y, r); c.fill(); c.translate(x, y - 1); c.scale(r / 19, r / 19); handset(c, "#fff", 0); c.restore() }
function take(c, x, y, r, t) { c.save(); c.fillStyle = "#30d158"; disc(c, x, y, r); c.fill(); c.translate(x, y); c.scale(r / 19, r / 19); handset(c, "#fff", -2.35 + 0.14 * Math.sin(t * 40) * (t * 1.2 % 1 < 0.5 ? 1 : 0)); c.restore() }
// picture left, words, keys right
function card(title, sub, keys, o) { o = o || {}
    return { notch: (c, G, t) => { keys.forEach((k, i) => key(c, k[0], G.w - 41 - 48 * (keys.length - 1 - i), 66, 19, k[1] || INK, 1)); word(c, title, 24, o.bar ? 55 : 58, 16.5, INK, { w: 600 }); if (o.bar) { word(c, sub, G.w - 41 - 48 * (keys.length - 1) - 34, 55, 13, DIM, { right: 1 }); A.progress(c, 24, 78, G.w - 52 - 48 * keys.length, o.bar, o.col) } else word(c, sub, 24, 78, 13, DIM); if (o.num) say(c, o.num, G.w - 22, 67, 34, o.col, { right: 1 }) },
        capsule: (c, G, t, it) => { at(c, 43, 39, o.s || 1.6, (o.big || it.icon)(t)); keys.forEach((k, i) => key(c, k[0], G.w - 39 - 48 * (keys.length - 1 - i), 39, 21, k[1] || INK, 1)); word(c, title, 78, o.bar ? 28 : 30, 15.5, INK, { w: 600 }); if (o.bar) A.progress(c, 80, 52, G.w - 90 - 21 - 48 * keys.length, o.bar, o.col); else word(c, o.sub2 || sub, 78, 49, 12.5, DIM); if (o.num) say(c, o.num, G.w - 32, 39, 32, o.col, { right: 1 }) } } }
function run(G, a, b, t) { return mix(G.bx, G.lx, e(a, b, t)) }
var L = [
{ name: "Timer finished", note: "the ring closes, bursts into confetti and rings; waves go out until you answer", face: "excited",
  icon: t => c => { c.rotate(Math.sin(t * 40) * 0.2 * (t * 1.1 % 1 < 0.55 ? 1 : 0)); A.I.timer(0.999, ORANGE)(c) }, card: card("Timer done", "10 minutes", [["plus"], ["x"]]),
  intro: (c, G, t) => { at(c, G.lx, G.cy, 1 + 0.2 * (e(0.55, 0.62, t) - e(0.62, 0.8, t)), A.I.timer(mix(0.97, 0.999, e(0, 0.5, t)), ORANGE)); say(c, t < 0.25 ? "0:01" : "0:00", G.rx, G.cy, 15.5, ORANGE, { right: 1 }) },
  fx: (c, G, t) => { for (var i = 0; i < 22; i++) { var k = cl((t - 0.56) / 1.1); if (k <= 0 || k >= 1) break; var a = i * 2.4, d = (30 + 26 * (i % 5)) * (1 - (1 - k) * (1 - k)); c.fillStyle = rgba([ORANGE, "#ffd60a", "#ff6b9a", "#5fd4cc"][i % 4], 1 - k); c.save(); c.translate(G.lx + d * Math.cos(a), G.cy + d * 0.45 * Math.sin(a) + 26 * k * k); c.rotate(a + 6 * k); c.fillRect(-2, -1.2, 4, 2.4); c.restore() } for (var j = 0; j < 3; j++) { var q = (t * 0.7 + j / 3) % 1; line(c, rgba(ORANGE, 0.28 * (1 - q) * G.o), 2); disc(c, G.notch ? G.lx : 43, G.notch ? G.cy : 39, 18 + 120 * q); c.stroke() } } },
{ name: "Alarm", note: "two bells land on the sleeping bot; it rattles itself awake and hops over as the clock", face: "annoyed",
  icon: t => ic.alarm(t, t * 1.1 % 1 < 0.6 ? 1 : 0),
  intro: (c, G, t) => { var d = back(0.2, 0.42, t), m = e(0.75, 1.15, t), k = e(0.62, 0.75, t), sh = t > 0.42 ? Math.sin(t * 60) * 1.3 : 0; bot(c, G.bx + sh, G.cy, t < 0.42 ? "sleepy" : "ouch", 0, { a: 1 - k }); if (t < 0.75) for (var s = -1; s < 2; s += 2) { c.save(); c.globalAlpha *= e(0.2, 0.3, t) * (1 - k); c.translate(G.bx + sh + s * 7, mix(-8, G.cy - 8.5, d)); c.rotate(s * 0.7); c.fillStyle = "#ffd60a"; c.beginPath(); c.arc(0, 0, 3.8, PI, 0); c.closePath(); c.fill(); c.restore() } at(c, mix(G.bx, G.lx, m), G.cy - 12 * Math.abs(Math.sin(m * PI * 2)) * (1 - m), 1, ic.alarm(t, 1), 0, k) },
  card: { notch: (c, G, t) => { key(c, "later", 41, 66, 19, INK, 1); key(c, "x", 89, 66, 19, INK, 1); word(c, "Wake up", 124, 58, 15, INK, { w: 600 }); word(c, "every weekday", 124, 76, 13, DIM); say(c, "7:30", G.w - 22, 67, 36, "#ffd60a", { right: 1 }) }, capsule: (c, G, t) => { key(c, "later", 39, 39, 22, INK, 1); key(c, "x", G.w - 39, 39, 22, INK, 1); say(c, "7:30", G.w / 2, 32, 32, "#ffd60a", { mid: 1 }); word(c, "Wake up", G.w / 2, 60, 12.5, DIM, { mid: 1 }) } } },
{ name: "Reminder", note: "a sticky note slaps onto the bot's face, peels off and sails to the left", face: "curious",
  icon: t => ic.note(e(3.1, 3.4, t)), card: card("Call the dentist", "Today at 15:00", [["check", "#7ee8c4"], ["later"]]),
  intro: (c, G, t) => { var d = e(0.2, 0.36, t), q = e(0.36, 0.42, t) - e(0.42, 0.56, t), m = e(0.66, 1.15, t); bot(c, G.bx + 3 * q, G.cy, t < 0.36 ? "calm" : "ouch", 0, { a: 1 - e(0.9, 1.1, t) }); at(c, mix(G.bx + 3 * q, G.lx, m), mix(-14, G.cy, d) - 9 * Math.sin(PI * m), mix(1.5, 1, d), ic.note(0), 0.5 * (1 - d) + 0.12 * (1 - m) - 0.7 * Math.sin(PI * m), e(0.2, 0.26, t)) } },
{ name: "Phone call", note: "the caller rolls in and ripples while the phone shakes; answered, it stays small with the time", stays: true,
  icon: () => ic.avatar(), right: (c, G, t) => { if (t < 3.6) at(c, G.rx - 9, G.cy, 0.85, cc => handset(cc, "#30d158", -2.35 + 0.2 * Math.sin(t * 40) * (t * 1.2 % 1 < 0.5 ? 1 : 0))); else { A.bars(c, G.rx - 34, G.cy, 14, t, "#30d158"); say(c, "0:0" + Math.floor(t - 3.6), G.rx, G.cy, 14.5, "#30d158", { right: 1 }) } }, rightAt: 0.6,
  intro: (c, G, t) => { var m = back(0.2, 0.7, t); bot(c, G.bx, G.cy, "left", 0, { a: 1 - e(0.45, 0.58, t) }); at(c, mix(-14, G.lx, m), G.cy, 1, ic.avatar(), 5 * (m - 1)) },
  fx: (c, G, t) => { if (t < 3.4) for (var j = 0; j < 3; j++) { var q = (t * 0.8 + j / 3) % 1; line(c, Qt.rgba(1, 0.55, 0.6, 0.4 * (1 - q) * e(0.6, 0.8, t)), 1.8); disc(c, G.notch ? G.lx : mix(G.lx, 43, G.o), mix(G.cy, G.notch ? G.cy : 39, G.o), 12 + 16 * q + 8 * G.o * q); c.stroke() } },
  card: { notch: (c, G, t) => { word(c, "Ada", 24, 57, 19, INK, { w: 600 }); word(c, "Video call, WhatsApp", 24, 78, 13, DIM); hang(c, G.w - 91, 66, 20); take(c, G.w - 42, 66, 20 + 2 * (e(3.3, 3.4, t) - e(3.4, 3.5, t)), t) }, capsule: (c, G, t) => { at(c, 43, 39, 1.9, ic.avatar()); word(c, "Ada", 80, 29, 17, INK, { w: 600 }); word(c, "Video call, WhatsApp", 80, 50, 12.5, DIM); hang(c, G.w - 89, 39, 21); take(c, G.w - 39, 39, 21 + 2 * (e(3.3, 3.4, t) - e(3.4, 3.5, t)), t) } } },
{ name: "Screenshot", note: "the bot blinks, the island flashes, and the picture shrinks out of the flash", face: "happy",
  icon: () => ic.shot(false), card: card("Screenshot", "Saved in Pictures", [["copy"], ["pen"]], { s: 1.9 }),
  intro: (c, G, t) => { bot(c, G.bx, G.cy, "calm", -1, { lid: 1 - e(0.18, 0.26, t) + e(0.42, 0.55, t), a: 1 - e(0.8, 1, t) }); var k = e(0.32, 0.95, t); at(c, mix(G.w / 2, G.lx, k), G.cy, mix(9, 1, Math.sqrt(k)), ic.shot(false), -0.25 * Math.sin(PI * k), e(0.3, 0.36, t)) },
  fx: (c, G, t) => { c.fillStyle = Qt.rgba(1, 1, 1, e(0.25, 0.32, t) - e(0.34, 0.7, t)); c.fillRect(-10, -10, G.w + 20, G.h + 20) } },
{ name: "Copied", note: "small: the bot splits in two; its double slides over and becomes the two sheets", small: true,
  icon: () => ic.sheets(1), right: (c, G) => word(c, "Copied", G.rx, G.cy, 14.5, INK, { right: 1, w: 600 }), rightAt: 1.05,
  intro: (c, G, t) => { var m = e(0.25, 0.85, t), k = e(0.7, 0.9, t); bot(c, G.bx, G.cy, "calm", -1, { a: 1 - e(0.85, 1, t) }); bot(c, mix(G.bx, G.lx, m), G.cy, "calm", -1, { a: (1 - k) * e(0.25, 0.32, t) }); at(c, mix(G.bx, G.lx, m), G.cy, 1, ic.sheets(k), 0, k) } },
{ name: "Download finished", note: "the last piece drops, the tray bounces and gets its tick, blue turns green", face: "happy",
  icon: () => ic.got(1, GREEN), card: card("holiday-video.mp4", "1.9 GB, in Downloads", [["folder", GREEN]]),
  intro: (c, G, t) => { var f = cl((t - 0.1) / 0.35), q = e(0.45, 0.52, t) - e(0.52, 0.72, t), col = blend("#4aa3ff", GREEN, e(0.5, 0.75, t)); c.save(); c.translate(G.lx, G.cy + 10); c.scale(1 + 0.18 * q, 1 - 0.3 * q); c.translate(0, -10); ic.got(e(0.6, 0.95, t), col)(c); if (f < 1) { c.fillStyle = "#4aa3ff"; rr(c, -2.5, -26 + 31 * f * f, 5, 5, 1.4); c.fill() } c.restore(); say(c, f < 1 ? "99%" : "100%", G.rx, G.cy, 15.5, col, { right: 1 }) } },
{ name: "Command finished", note: "the blinking cursor flips over into a green tick; a red cross when it failed", face: "cool",
  icon: t => ic.term(1, t), card: card("npm run build", "Done in 2 min 14 s", [["retry", GREEN]]),
  intro: (c, G, t) => { var f = e(0.5, 0.85, t); c.save(); c.translate(G.lx, G.cy); c.scale(1, Math.max(0.04, Math.abs(Math.cos(PI * f)))); ic.term(f < 0.5 ? 0 : e(0.68, 1, t), t)(c); c.restore(); say(c, t < 0.3 ? "2:13" : "2:14", G.rx, G.cy, 15.5, blend("#c9d3d0", GREEN, f), { right: 1 }) } },
{ name: "Printing", note: "the bot sticks its tongue out: it is the page; the printer keeps feeding while it prints", stays: true,
  icon: t => ic.printer(t), right: (c, G) => say(c, "2/5", G.rx, G.cy, 15.5, "#c9baff", { right: 1 }), rightAt: 1.1, card: card("report.pdf", "Page 2 of 5", [["x"]], { bar: 0.4, col: "#b9a5ff" }),
  intro: (c, G, t) => { var k = e(0.2, 0.55, t), m = e(0.65, 1.15, t), q = e(0.55, 0.72, t); bot(c, G.bx, G.cy - 2, "cheeky", 0, { a: 1 - q }); if (t < 0.72) { c.save(); c.globalAlpha *= 1 - q; c.fillStyle = INK; rr(c, G.bx - 4, G.cy + 3, 8, 13 * k, 1.4); c.fill(); c.restore() } at(c, mix(G.bx, G.lx, m), G.cy, 1, ic.printer(t), 0, q) } },
{ name: "Updates ready", note: "two arrows whirl round the bot and roll it across", face: "curious",
  icon: t => ic.turn(t * 1.6), card: card("12 updates", "1.1 GB to download", [["down", "#8b9dff"]]),
  intro: (c, G, t) => { var a = e(0.15, 0.35, t), m = e(0.6, 1.15, t); bot(c, mix(G.bx, G.lx, m), G.cy, "dizzy", 0, { s: mix(1, 0.62, a), rot: -6.28 * m, a: 1 - e(0.95, 1.12, t) }); at(c, mix(G.bx, G.lx, m), G.cy, mix(1.6, 1, a), ic.turn(1.6 * 1.15 - 11 * (1 - e(0.1, 1.15, t))), 0, a) } },
{ name: "Recording saved", note: "the red dot stretches into the film, with its first picture inside", face: "happy",
  icon: () => ic.shot(true), card: card("Recording saved", "1:24, 38 MB", [["play", "#ff8a80"], ["folder"]], { s: 1.9 }),
  intro: (c, G, t) => { var k = back(0.35, 0.8, t), z = e(0.35, 0.6, t); if (z < 1) at(c, G.lx, G.cy, 1, cc => { cc.fillStyle = "#ff453a"; var w = mix(6, 11, cl(k)), h = mix(6, 8.5, cl(k)); rr(cc, -w, -h, 2 * w, 2 * h, mix(6, 4, z)); cc.fill() }, 0, 1 - e(0.55, 0.6, t)); at(c, G.lx, G.cy, 0.6 + 0.4 * k, ic.shot(true), 0, e(0.45, 0.6, t)); say(c, "1:24", G.rx, G.cy, 15.5, "#ff6a60", { right: 1 }) } },
{ name: "App did not open", note: "the app's tile starts to rise, cracks in two and leans apart; the bot is shaken", face: "ouch",
  icon: () => ic.crack(1), card: card("Files did not open", "It closed by itself", [["retry", RED]]),
  intro: (c, G, t) => { var u = back(0.15, 0.45, t), k = back(0.55, 0.85, t) * (t > 0.55 ? 1 : 0), sh = t > 0.45 && t < 0.6 ? Math.sin(t * 90) * 1.4 : 0; at(c, G.lx + sh, mix(34, G.cy, u), 1, ic.crack(k)); bot(c, G.bx + sh, G.cy, t < 0.5 ? "left" : "ouch", 0) } },
{ name: "File tray", note: "small: you drop a file, the bot eats it and spits it into the tray", small: true,
  icon: () => ic.kept(1), right: (c, G) => word(c, "3 files", G.rx, G.cy, 14.5, "#ffc66e", { right: 1, w: 600 }), rightAt: 1.1,
  intro: (c, G, t) => { var f = e(0.15, 0.42, t), m = e(0.62, 1, t), chew = t > 0.42 && t < 0.62; bot(c, G.bx, G.cy, t < 0.42 ? "excited" : chew ? "ouch" : "kiss", 0, { a: 1 - e(0.95, 1.1, t), s: chew ? 1 + 0.08 * Math.sin(t * 60) : 1 }); if (f < 1) at(c, G.bx, mix(-14, G.cy + 3, f), mix(1.1, 0.25, f), ic.file(), 0.3 * (1 - f)); if (m > 0 && m < 1) at(c, mix(G.bx - 8, G.lx, m), G.cy - 3 - 13 * Math.sin(PI * m), mix(0.3, 0.72, m), ic.file(), -6.28 * m); at(c, G.lx, G.cy, 1, m < 1 ? cc => { cc.fillStyle = "#ffb84d"; rr(cc, -10.4, 1.6, 20.8, 9.4, 3); cc.fill() } : ic.kept(1), 0, e(0.4, 0.6, t)) } },
// ── the computer ──
{ name: "Caps lock", note: "small: the key goes down, the small a grows into a big A and its light comes on", small: true,
  icon: () => ic.cap(1, 1), right: (c, G) => word(c, "Caps on", G.rx, G.cy, 14.5, INK, { right: 1, w: 600 }), rightAt: 0.8,
  intro: (c, G, t) => { bot(c, G.bx, G.cy, t < 0.45 ? "left" : "excited", 0, { a: 1 - e(0.65, 0.8, t), s: 1 + 0.18 * e(0.42, 0.5, t) }); at(c, G.lx, G.cy, 1, ic.cap(e(0.45, 0.62, t), e(0.38, 0.45, t)), 0, e(0.1, 0.25, t)) } },
{ name: "Keyboard language", note: "small: the bot says it: a speech bubble floats over and the letter flips", small: true,
  icon: () => ic.bubble("é", 1), right: (c, G) => word(c, "Français", G.rx, G.cy, 14.5, "#ffc1e3", { right: 1, w: 600 }), rightAt: 1.05,
  intro: (c, G, t) => { var g = back(0.2, 0.45, t), m = e(0.45, 0.95, t), f = Math.abs(Math.cos(PI * e(0.85, 1.1, t))); bot(c, G.bx, G.cy, t < 0.5 ? "whistle" : "calm", 0, { a: 1 - e(0.85, 1, t) }); at(c, mix(G.bx - 18, G.lx, m), G.cy - 5 * Math.sin(PI * m), Math.max(0.01, g), ic.bubble(t < 0.98 ? "a" : "é", f), 0, e(0.2, 0.25, t)) } },
{ name: "Sound output", note: "small: headphones drop onto the bot, it nods to the music, they slide off to the left", small: true,
  icon: t => c => { c.translate(0, -1.2 * Math.abs(Math.sin(t * 6))); ic.phones()(c) }, right: (c, G) => word(c, "Headphones", G.rx, G.cy, 14.5, "#8fe6df", { right: 1, w: 600 }), rightAt: 1.1,
  intro: (c, G, t) => { var d = back(0.15, 0.38, t), n = t > 0.38 && t < 0.8 ? 1.8 * Math.sin((t - 0.38) * 15) : 0, m = e(0.8, 1.15, t); bot(c, G.bx, G.cy + n, t < 0.35 ? "calm" : "whistle", 0, { a: 1 - e(0.85, 1, t), s: 0.85 }); at(c, mix(G.bx, G.lx, m), mix(-14, G.cy, d) + n - 6 * Math.sin(PI * m), mix(1.12, 1, m), ic.phones(), -0.4 * Math.sin(PI * m)) } },
{ name: "Mouse or keyboard battery", note: "small: the mouse runs in, gets slower, runs empty and tips over", small: true,
  icon: () => ic.mouse(0.08, 0.32), right: (c, G) => say(c, "Mouse 8%", G.rx, G.cy, 14.5, "#ff8a80", { right: 1 }), rightAt: 1.05,
  intro: (c, G, t) => { var m = 1 - Math.pow(1 - cl((t - 0.12) / 0.6), 3); bot(c, G.bx, G.cy, t < 0.75 ? "left" : "cry", 0, { a: 1 - e(0.9, 1.02, t) }); at(c, mix(-12, G.lx, m), G.cy + Math.sin(t * 50) * (1 - m), 1, ic.mouse(mix(0.7, 0.08, e(0.15, 0.75, t)), 0.32 * back(0.75, 1.05, t))) } },
{ name: "New wallpaper colors", note: "small: the bot shakes itself and four drops of the new colors fly off and circle", small: true,
  icon: t => ic.drops(1, t), right: (c, G) => word(c, "New colors", G.rx, G.cy, 14.5, "#a9efe3", { right: 1, w: 600 }), rightAt: 1.1,
  intro: (c, G, t) => { var sh = t > 0.15 && t < 0.5 ? Math.sin(t * 70) * 0.3 : 0, cs = ["#89e6d6", "#ffb38a", "#c9a6ff", "#ffe08a"]; bot(c, G.bx, G.cy, t < 0.5 ? "dizzy" : "star", 0, { rot: sh, a: 1 - e(0.95, 1.08, t) }); for (var i = 0; i < 4; i++) { var m = e(0.3 + 0.08 * i, 0.85 + 0.08 * i, t), a = PI / 2 * i + 0.8 * t; if (t < 0.3 + 0.08 * i) continue; c.fillStyle = cs[i]; disc(c, mix(G.bx, G.lx, m) + 5.6 * m * Math.cos(a), G.cy - 12 * Math.sin(PI * m) + 5.6 * m * Math.sin(a), 4.4); c.fill() } } },
{ name: "Weather", note: "a cloud drifts in and it rains through the whole island; the bot does not like it", face: "uneasy",
  icon: t => ic.cloud(t), card: card("Rain in 20 min", "until about 17:00", [], { num: "14°", col: "#8cc8ff" }),
  intro: (c, G, t) => { at(c, mix(-18, G.lx, e(0.1, 0.95, t)), G.cy + 1.5 * Math.sin(t * 5), 1, ic.cloud(t)); bot(c, G.bx, G.cy, t < 0.75 ? "left" : "uneasy", 0) },
  fx: (c, G, t) => { var v = e(0.7, 1.4, t) - e(3.6, 3.9, t); if (v > 0) for (var i = 0; i < 34; i++) { var k = (t * (1.1 + 0.1 * (i % 4)) + Math.abs(Math.sin(i * 12.9898) * 43758.5) % 1) % 1, x = (i * 0.618 % 1) * (G.w + 20); line(c, Qt.rgba(0.48, 0.74, 1, 0.34 * v), 1.4); c.beginPath(); c.moveTo(x, (G.h + 14) * k - 10); c.lineTo(x - 2.4, (G.h + 14) * k - 2); c.stroke() } } },
{ name: "Welcome back", note: "the sleeping bot opens its eyes, hops across and grows to greet you with what you missed", face: null,
  icon: t => c => bot(c, 0, 0, "happy", t), right: (c, G) => say(c, "11:00", G.rx, G.cy, 15.5, INK, { right: 1 }), rightAt: 1.1, back: true,
  intro: (c, G, t) => { var m = e(0.55, 1.15, t); bot(c, mix(G.bx, G.lx, m), G.cy - 7 * Math.abs(Math.sin(PI * 2 * m)), t < 0.35 ? "sleepy" : "happy", 0, { s: 1 + 0.15 * (e(0.35, 0.42, t) - e(0.42, 0.55, t)) }) },
  card: { notch: (c, G, t) => { word(c, "Welcome back, Yemi", 24, 58, 17.5, INK, { w: 600 }); word(c, "3 messages and 1 event today", 24, 78, 13, DIM); at(c, G.w - 40, 66, 1.15, ic.tiles(e(1.4, 2, t))) }, capsule: (c, G, t) => { bot(c, 46, 39, "happy", t, { s: 1.7 }); word(c, "Welcome back, Yemi", 86, 30, 15.5, INK, { w: 600 }); word(c, "3 messages, 1 event", 86, 49, 12.5, DIM); at(c, G.w - 42, 39, 1.2, ic.tiles(e(1.4, 2, t))) } } },
{ name: "Wi-Fi", note: "small, when the island is used alone: the waves rise one by one out of the bot's mouth", small: true,
  icon: t => ic.wifi(1), right: (c, G) => word(c, "Home", G.rx, G.cy, 14.5, INK, { right: 1, w: 600 }), rightAt: 1.05,
  intro: (c, G, t) => { var m = e(0.75, 1.15, t); bot(c, G.bx, G.cy + 4 * e(0.15, 0.3, t), "kiss", 0, { a: 1 - e(0.22, 0.36, t) }); at(c, mix(G.bx, G.lx, m), G.cy, 1, ic.wifi(cl((t - 0.3) / 0.45)), 0, e(0.24, 0.34, t)) } },
{ name: "Bluetooth", note: "when the island is used alone: the two earbuds jump apart, each with its own battery", face: null,
  icon: () => ic.buds(1), right: (c, G) => word(c, "Connected", G.rx, G.cy, 14.5, "#7db8ff", { right: 1, w: 600 }), rightAt: 1.05,
  intro: (c, G, t) => { var u = back(0.2, 0.5, t); bot(c, G.bx, G.cy, t < 0.5 ? "left" : "whistle", 0, { a: 1 - e(0.85, 1, t) }); at(c, G.lx, mix(32, G.cy, u), 1, ic.buds(back(0.5, 0.8, t) * (t > 0.5 ? 1 : 0))) },
  card: (() => { var three = (c, x, y, r, t) => [["L", 0.8], ["R", 0.76], ["C", 0.45]].forEach((v, i) => at(c, x - (2 - i) * (2 * r + 9), y, 1, cc => { A.ring(cc, r, 3, v[1] < 0.5 ? "#ffd60a" : "#30d158", v[1] * e(1.4 + 0.12 * i, 2.1 + 0.12 * i, t)); word(cc, v[0], 0, 0, 11, INK, { mid: 1, w: 700 }) })); return { notch: (c, G, t) => { word(c, "Galaxy Buds", 24, 58, 17, INK, { w: 600 }); word(c, "Left 80%, right 76%, case 45%", 24, 78, 13, DIM); three(c, G.w - 38, 66, 15, t) }, capsule: (c, G, t) => { at(c, 43, 39, 1.6, ic.buds(1)); word(c, "Galaxy Buds", 78, 30, 15.5, INK, { w: 600 }); word(c, "Connected", 78, 49, 12.5, DIM); three(c, G.w - 36, 39, 13, t) } } })() },
{ name: "Messages waiting", note: "small, when the island is used alone: the tiles drop into a pile and the bot keeps an eye on them", small: true, stays: true, keep: "left",
  icon: t => ic.tiles(cl((t - 0.2) / 0.8)), iconAt: 0.2, word: "3" },
{ name: "VPN", note: "small: a shield comes down round the bot and locks with a tick", small: true,
  icon: () => ic.shield(1), right: (c, G) => word(c, "VPN on", G.rx, G.cy, 14.5, "#7fe8c0", { right: 1, w: 600 }), rightAt: 1.1,
  intro: (c, G, t) => { var d = back(0.15, 0.42, t), m = e(0.7, 1.15, t); bot(c, mix(G.bx, G.lx, m), G.cy, t < 0.42 ? "calm" : "cool", 0, { s: 1 - 0.45 * e(0.4, 0.55, t), a: 1 - e(0.62, 0.78, t) }); at(c, mix(G.bx, G.lx, m), mix(-20, G.cy, d), 1 + 0.25 * (1 - e(0.42, 0.6, t)), ic.shield(e(0.75, 1.05, t))) } },
{ name: "USB stick", note: "the stick pushes in from the left edge with a click and a spark; the bot jumps", face: "curious",
  icon: () => ic.usb(), card: card("USB stick", "12 of 32 GB used", [["folder", "#ffcf5c"], ["eject"]], { bar: 0.375, col: "#ffcf5c" }),
  intro: (c, G, t) => { var a = e(0.1, 0.35, t), b = back(0.4, 0.6, t), h = t > 0.55 && t < 0.8 ? 6 * Math.sin(PI * (t - 0.55) / 0.25) : 0; bot(c, G.bx, G.cy - h, t < 0.55 ? "left" : "excited", 0); at(c, mix(mix(-16, G.lx - 9, a), G.lx, t > 0.4 ? b : 0), G.cy, 1, ic.usb()); var k = cl((t - 0.52) / 0.3); if (k > 0 && k < 1) for (var i = 0; i < 5; i++) { line(c, rgba("#ffe08a", 1 - k), 1.8); c.beginPath(); var an = -0.9 + 0.45 * i, x = G.lx + 14; c.moveTo(x + 6 * k * Math.cos(an), G.cy + 6 * k * Math.sin(an)); c.lineTo(x + 5 + 11 * k * Math.cos(an), G.cy + 11 * k * Math.sin(an)); c.stroke() } } },
{ name: "Your screen is shared", note: "a screen draws itself round the bot, which becomes the live dot; it stays while you share", stays: true,
  icon: t => ic.share(t), right: (c, G) => word(c, "Live", G.rx, G.cy, 15, "#ff9ad8", { right: 1, w: 650 }), rightAt: 1.1, card: card("Sharing your screen", "in Zoom, whole screen", [["stop"]]),
  intro: (c, G, t) => { var k = e(0.15, 0.45, t), m = e(0.7, 1.15, t), q = e(0.45, 0.65, t), x = mix(G.bx, G.lx, m); bot(c, x, G.cy, "curious", 0, { s: 1 - 0.7 * q, a: 1 - e(0.55, 0.65, t) }); if (q < 1) { c.save(); c.globalAlpha *= 1 - q; line(c, "#ff6ec7", 2); var w = 32, h = 22; c.beginPath(); c.moveTo(G.bx - w / 2, G.cy + h / 2); c.lineTo(G.bx - w / 2, G.cy + h / 2 - h * cl(k * 4)); if (k > 0.25) c.lineTo(G.bx - w / 2 + w * cl(k * 4 - 1), G.cy - h / 2); if (k > 0.5) c.lineTo(G.bx + w / 2, G.cy - h / 2 + h * cl(k * 4 - 2)); if (k > 0.75) c.lineTo(G.bx + w / 2 - w * cl(k * 4 - 3), G.cy + h / 2); c.stroke(); c.restore() } at(c, x, G.cy, mix(1.4, 1, q), ic.share(t), 0, q) } },
{ name: "Second screen", note: "the bot's two eyes grow into two screens; press extend or mirror", face: "curious",
  icon: () => ic.two(1), card: card("Second screen", "1920 x 1080, HDMI", [["extend", "#7fd0ff"], ["mirror"]]),
  intro: (c, G, t) => { var k = e(0.2, 0.55, t), m = e(0.65, 1.15, t), x = mix(G.bx, G.lx, m); bot(c, G.bx, G.cy, "curious", -1, { a: 1 - e(0.2, 0.32, t) }); at(c, x, G.cy, mix(0.5, 1, k), ic.two(1), 0, e(0.2, 0.36, t)) } }
];
L.forEach((x, i) => x.no = 12 + i);
function island(c, it, notch, t, cx, y, k) {
    var o = it.small ? 0 : e(1.1, 1.5, t) - e(3.6, 4, t), a = Z.size(notch ? "notch" : "capsule", "small", 1080), b = Z.size(notch ? "notch" : "capsule", "mid", 1080), G = { notch: notch, w: mix(a.w, b.w, o), h: mix(a.h, b.h, o), r: mix(a.r, b.r, o), cy: 18, o: o }
    var pad = mix(a.pad, notch ? 24 : a.pad, o), off = it.small ? 3.2 : 4, gone = it.stays ? 0 : e(off, off + 0.25, t); G.lx = pad + 11; G.rx = G.w - pad; G.bx = B.place(notch ? 1 : 0, G.w, 36)
    c.save(); c.translate(cx - G.w * k / 2, y); c.scale(k, k); A.outline(c, G); c.fillStyle = A.BODY; c.fill(); if (!notch) { line(c, Qt.rgba(1, 1, 1, 0.07), 1); c.stroke() }
    c.save(); A.outline(c, G); c.clip()
    var row = (notch ? 1 : 1 - e(0, 0.35, o)) * (1 - gone); c.save(); c.globalAlpha *= 1 - gone; if (it.fx) it.fx(c, G, t); c.restore()
    if (row > 0.01) { c.save(); c.globalAlpha *= row
        if (it.intro && t < 1.15) it.intro(c, G, t)
        else if (t >= (it.iconAt || 0)) at(c, G.lx, G.cy, 1, it.icon(t))
        if (it.word && t > 0.9) word(c, it.word, G.lx + 20, G.cy, 14.5, rgba("#f3f5f4", e(0.9, 1.1, t)), { w: 700 })
        if (it.right && t > it.rightAt) { var q = back(it.rightAt, it.rightAt + 0.3, t); c.save(); c.globalAlpha *= cl(q * 1.4); c.translate(0, 7 * (1 - q)); it.right(c, G, t); c.restore() }
        if (notch && it.face && o > 0.3) bot(c, G.bx, G.cy, it.face, t, { a: e(0.4, 0.9, o) })
        c.restore() }
    if (it.keep) bot(c, G.bx, G.cy, t < 1.2 ? "left" : t < 2.4 ? "calm" : "left", t % 8)
    else if (gone > 0) bot(c, G.bx, G.cy, it.face === "excited" || it.face === "happy" ? "happy" : "calm", 0, { a: e(off + 0.2, off + 0.5, t), lid: e(off + 0.3, off + 0.5, t) })
    var d = e(0.45, 1, o); if (d > 0.01) { c.save(); c.globalAlpha *= d; c.translate(0, 10 * (1 - d)); it.card[notch ? "notch" : "capsule"](c, G, t, it); c.restore() }
    c.restore(); c.restore()
}
function draw(c, W, H, i, t) {
    var it = L[i], g = c.createLinearGradient(0, 0, W, H); g.addColorStop(0, "#5f8d86"); g.addColorStop(0.5, "#a9b89c"); g.addColorStop(1, "#4d6f7a"); c.fillStyle = g; c.fillRect(0, 0, W, H)
    c.fillStyle = "rgba(0,0,0,0.55)"; c.fillRect(0, 288, W, 14); c.fillStyle = "#0c1110"; c.fillRect(0, 290, W, 10)
    island(c, it, true, t, W / 2, 0, 2.3); island(c, it, false, t, W / 2, 320, 2.3)
    c.fillStyle = "#0c1110"; c.fillRect(0, 540, W, H - 540); word(c, it.no + "  " + it.name, 40, 575, 30, "#ffffff", { w: 700 }); word(c, it.note, 40, 612, 20, "#b9c4c1") }
// notch and capsule beside each other, as they are when they speak
function sheet(c, W, H, notch, from, to) {
    c.fillStyle = "#87a39b"; c.fillRect(0, 0, W, H); var rowH = 146
    for (var i = from; i < to; i++) { var y = (i - from) * rowH; c.fillStyle = (i - from) % 2 ? "#7f9b94" : "#8fa9a1"; c.fillRect(0, y, W, rowH); var t = L[i].small ? 2 : 2.6; island(c, L[i], true, t, 340, y, 1.1); island(c, L[i], false, t, 880, y + 14, 1.2); word(c, L[i].no + "  " + L[i].name, 24, y + rowH - 18, 19, "#0c1110", { w: 700 }) } }
