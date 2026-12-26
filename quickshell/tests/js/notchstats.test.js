// The island's Stats card logic (qi/yemi/notchstats/notchstats.js).
const test = require("node:test");
const assert = require("node:assert");
const fs = require("fs");
const path = require("path");
const vm = require("vm");

const src = fs.readFileSync(path.join(__dirname, "../../qi/yemi/notchstats/notchstats.js"), "utf8").replace(".pragma library", "");
const C = {};
vm.runInNewContext(src + "\nthis.S={COLOURS,LIMITS,LIVE_N,DAY_BUCKETS,level,batteryLevel,colour,bytes,pair,rate,pct,memSplit,uptimeText,minutesText,batteryLine,temps,fan,pushLive,freshLive,bucket,series,niceMax,graphPoints,gpuView,pingMs,pingLine,pingLevel,powerName,nextPower,canQuit};", C);
const S = C.S;
const J = v => JSON.parse(JSON.stringify(v));

test("warnings: amber then red, battery only while draining", () => {
    assert.strictEqual(S.level("cpu", 50), "ok");
    assert.strictEqual(S.level("cpu", 75), "warn");
    assert.strictEqual(S.level("cpu", 95), "hot");
    assert.strictEqual(S.level("temp", 85), "warn");
    assert.strictEqual(S.level("nope", 99), "ok");
    assert.strictEqual(S.level("cpu", null), "ok");
    assert.strictEqual(S.colour("cpu", "ok"), S.COLOURS.cpu);
    assert.strictEqual(S.colour("cpu", "hot"), S.COLOURS.hot);
    assert.strictEqual(S.batteryLevel({ pct: 6, status: "Discharging" }), "hot");
    assert.strictEqual(S.batteryLevel({ pct: 15, status: "Discharging" }), "warn");
    assert.strictEqual(S.batteryLevel({ pct: 6, status: "Charging" }), "ok");
    assert.strictEqual(S.batteryLevel(null), "ok");
});

test("units", () => {
    assert.strictEqual(S.bytes(0), "0 B");
    assert.strictEqual(S.bytes(512), "512 B");
    assert.strictEqual(S.bytes(2048), "2.0 KB");
    assert.strictEqual(S.bytes(180 * 1024), "180 KB");
    assert.strictEqual(S.bytes(2.4 * 1048576), "2.4 MB");
    assert.strictEqual(S.bytes(16 * 1073741824), "16.0 GB");
    assert.strictEqual(S.rate(2.4 * 1048576), "2.4 MB/s");
    assert.strictEqual(S.pair(4.0 * 1073741824, 7.44 * 1073741824), "4.0 / 7.4 GB");
    assert.strictEqual(S.pair(281 * 1073741824, 476 * 1073741824), "281 / 476 GB");
    assert.strictEqual(S.pct(23.6), "24%");
    assert.strictEqual(S.pct(null), "--");
    assert.strictEqual(S.uptimeText(7955), "2h 12m");
    assert.strictEqual(S.uptimeText(3 * 86400 + 4 * 3600), "3d 4h");
    assert.strictEqual(S.uptimeText(59), "0m");
    assert.strictEqual(S.minutesText(80), "1h 20m");
    assert.strictEqual(S.minutesText(8), "8 min");
});

test("memory split: programs, cache, free", () => {
    const m = S.memSplit({ total: 100, apps: 60, cache: 30, free: 10 });
    assert.strictEqual(m.apps, 0.6); assert.strictEqual(m.cache, 0.3); assert.ok(Math.abs(m.free - 0.1) < 1e-9);
    const full = S.memSplit({ total: 100, apps: 80, cache: 40 });   // never more than the total
    assert.ok(Math.abs(full.cache - 0.2) < 1e-9 && full.free === 0);
    assert.deepStrictEqual(J(S.memSplit(null)), { apps: 0, cache: 0, free: 1 });
});

test("battery line", () => {
    assert.strictEqual(S.batteryLine({ status: "Discharging", minutes: 8 }), "8 min left");
    assert.strictEqual(S.batteryLine({ status: "Charging", minutes: 80 }), "Full in 1h 20m");
    assert.strictEqual(S.batteryLine({ status: "Full" }), "Full");
    assert.strictEqual(S.batteryLine({ status: "Discharging" }), "On battery");
    assert.strictEqual(S.batteryLine(null), "No battery");
});

test("temperatures: CPU, SSD, the hottest other", () => {
    const list = [{ chip: "coretemp", label: "Core 0", c: 52 }, { chip: "nvme", label: "Composite", c: 34.6 },
                  { chip: "dell_ddv", label: "Ambient", c: 41 }, { chip: "BAT0", label: "BAT0", c: 30 }];
    assert.deepStrictEqual(J(S.temps(list, 52)), [{ label: "CPU", c: 52 }, { label: "SSD", c: 34.6 }, { label: "Board", c: 41 }]);
    assert.deepStrictEqual(J(S.temps([], null)), []);
});

test("fan: prefers one with a known top speed", () => {
    const f = S.fan([{ rpm: 2196, max: null }, { rpm: 2196, max: 5800 }]);
    assert.strictEqual(f.rpm, 2196);
    assert.ok(Math.abs(f.frac - 2196 / 5800) < 1e-9);
    assert.strictEqual(S.fan([{ rpm: 900, max: null }]).frac, null);
    assert.strictEqual(S.fan([]), null);
});

test("history: live buffer, hour and day", () => {
    let buf = [];
    for (let i = 0; i < 50; i++) buf = S.pushLive(buf, { cpu: i, mem: 1, down: i, up: 0 });
    assert.strictEqual(buf.length, S.LIVE_N);
    assert.strictEqual(buf[buf.length - 1].cpu, 49);
    assert.deepStrictEqual(J(S.series("cpu", "1m", buf, [], 0)).slice(-2), [48, 49]);
    const now = 100000;
    const points = [];
    for (let i = 0; i < 1440; i++) points.push({ t: now - (1439 - i) * 60, cpu: i < 720 ? 20 : 80, mem: 50, down: 10, up: 1 });
    assert.strictEqual(S.series("cpu", "1h", [], points, now).length, 61);
    const day = S.series("cpu", "24h", [], points, now);
    assert.strictEqual(day.length, S.DAY_BUCKETS);
    assert.strictEqual(day[0], 20);
    assert.strictEqual(day[day.length - 1], 80);
    const net = S.series("net", "1h", [], points, now);
    assert.strictEqual(net.down.length, 61);
    assert.strictEqual(net.up[0], 1);
    assert.deepStrictEqual(J(S.bucket([1, 2, 3], 5)), [1, 2, 3]);
    assert.deepStrictEqual(J(S.bucket([1, 3, 5, 7], 2)), [2, 6]);
});

test("graph: scale and points", () => {
    assert.strictEqual(S.niceMax([0, 10]), 65536);
    assert.strictEqual(S.niceMax([3000000]), 4194304);
    assert.deepStrictEqual(J(S.graphPoints([0, 50, 100], 100, 40, 100)), [{ x: 0, y: 40 }, { x: 50, y: 20 }, { x: 100, y: 0 }]);
    assert.deepStrictEqual(J(S.graphPoints([5], 100, 40, 100)), []);
    assert.strictEqual(S.graphPoints([0, 200], 10, 10, 100)[1].y, 0);
});

test("GPU ring: busy %, or its clock", () => {
    assert.deepStrictEqual(J(S.gpuView({ kind: "busy", pct: 14 })), { pct: 14, value: "14%", detail: "Busy" });
    assert.deepStrictEqual(J(S.gpuView({ kind: "clock", pct: 27, mhz: 300, maxMhz: 1100 })), { pct: 27, value: "300", detail: "MHz of 1100" });
    assert.strictEqual(S.gpuView(null).value, "--");
});

test("cached minute: drops samples from before a gap", () => {
    const buf = [{ t: 100, cpu: 1 }, { t: 110, cpu: 2 }, { t: 700, cpu: 3 }, { t: 702, cpu: 4 }];
    assert.deepStrictEqual(J(S.freshLive(buf, 90)).map(x => x.cpu), [3, 4]);
    assert.deepStrictEqual(J(S.freshLive(buf.slice(0, 2), 90)).map(x => x.cpu), [1, 2]);
    assert.deepStrictEqual(J(S.freshLive([], 90)), []);
    assert.deepStrictEqual(J(S.freshLive(null, 90)), []);
});

test("ping: the time from ping's line, levels, no reply", () => {
    assert.strictEqual(S.pingMs("64 bytes from 1.1.1.1: icmp_seq=1 ttl=57 time=23.4 ms"), 23);
    assert.strictEqual(S.pingMs("time<1 ms"), 1);
    assert.strictEqual(S.pingMs("1 packets transmitted, 0 received, 100% packet loss"), null);
    assert.strictEqual(S.pingLine(23), "23 ms");
    assert.strictEqual(S.pingLine(null), "no reply");
    assert.strictEqual(S.pingLevel(30), "ok");
    assert.strictEqual(S.pingLevel(90), "warn");
    assert.strictEqual(S.pingLevel(200), "crit");
    assert.strictEqual(S.pingLevel(null), "crit");
});

test("power mode: names, and a tap moves to the next (no Performance where the machine lacks it)", () => {
    assert.strictEqual(S.powerName("saver"), "Saver");
    assert.strictEqual(S.powerName("balanced"), "Balanced");
    assert.strictEqual(S.nextPower("saver", true), "balanced");
    assert.strictEqual(S.nextPower("balanced", true), "performance");
    assert.strictEqual(S.nextPower("performance", true), "saver");
    assert.strictEqual(S.nextPower("balanced", false), "saver");
    assert.strictEqual(S.nextPower("performance", false), "saver");
});

test("quit an app: ordinary apps yes, the desktop, shell, sound and kernel threads never", () => {
    assert.ok(S.canQuit("firefox"));
    assert.ok(S.canQuit("Web Content"));
    for (const n of ["quickshell", "Hyprland", "niri", "pipewire", "wireplumber", "systemd", "kworker/3:1", "", null])
        assert.ok(!S.canQuit(n), n);
});
