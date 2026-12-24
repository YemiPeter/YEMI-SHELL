#!/usr/bin/env python3
"""YEMI-Shell: the island's Stats card reads the machine here (owner, 2026-12-24).

  stats-probe.py live [seconds]   one JSON line per tick while the Stats card shows (default 1.5 s):
                                  CPU (total, each core, GHz, temperature), memory split (apps, cache,
                                  free, swap), disk (space, read and write speed), GPU (busy % when the
                                  driver tells, else its clock), network speed, temperatures, fans,
                                  battery, uptime, load and the busiest apps.
  stats-probe.py record           one history point (CPU, memory, network) into
                                  ~/.local/state/yemi-shell/stats-history.json; the shell runs it once a
                                  minute so the card can show the last hour and the last 24 hours, and
                                  today's network total. Keeps 24 hours.

Only reads /proc and /sys; needs no root and starts nothing. Pure functions are tested in
tests/test_stats_probe.py.
"""
import datetime as dt
import glob
import json
import os
import re
import sys
import time

HISTORY = os.path.expanduser("~/.local/state/yemi-shell/stats-history.json")
KEEP_S = 24 * 3600
FIRST_S = 0.35             # the first live reading, after this long
MIN_GAP_S = 20             # closer runs are ignored (a point needs a real span)
MAX_GAP_S = 10 * 60          # a longer gap (asleep, shell off) starts the deltas afresh
VIRTUAL_NET = re.compile(r"^(lo|veth|docker|br-|virbr|vnet|tun|tap|wg|tailscale|zt)")
WHOLE_DISK = re.compile(r"^(nvme\d+n\d+|sd[a-z]+|vd[a-z]+|hd[a-z]+|mmcblk\d+)$")


def read(path, default=""):
    try:
        with open(path) as f:
            return f.read().strip()
    except OSError:
        return default


def num(path, default=None):
    try:
        return float(read(path))
    except ValueError:
        return default


# ---- pure parsing (tested) -----------------------------------------------------------------------
def parse_cpu(stat_text):
    """/proc/stat -> {"all": (idle, total), "cores": [(idle, total), ...]}"""
    out = {"all": (0, 0), "cores": []}
    for line in stat_text.splitlines():
        if not line.startswith("cpu"):
            continue
        parts = line.split()
        vals = [int(x) for x in parts[1:]]
        idle = vals[3] + (vals[4] if len(vals) > 4 else 0)
        total = sum(vals[:8])
        if parts[0] == "cpu":
            out["all"] = (idle, total)
        else:
            out["cores"].append((idle, total))
    return out


def busy(prev, now):
    """Fraction busy between two (idle, total) samples, 0..1."""
    d_total = now[1] - prev[1]
    d_idle = now[0] - prev[0]
    if d_total <= 0:
        return 0.0
    return max(0.0, min(1.0, 1 - d_idle / d_total))


def parse_meminfo(text):
    """Bytes: total, apps (used by programs), cache (can be freed), free, swapTotal, swapUsed."""
    kb = {}
    for line in text.splitlines():
        m = re.match(r"(\w+):\s+(\d+)", line)
        if m:
            kb[m.group(1)] = int(m.group(2)) * 1024
    total = kb.get("MemTotal", 0)
    free = kb.get("MemFree", 0)
    avail = kb.get("MemAvailable", free)
    cache = kb.get("Cached", 0) + kb.get("Buffers", 0) + kb.get("SReclaimable", 0) - kb.get("Shmem", 0)
    cache = max(0, min(cache, total - free))
    apps = max(0, total - avail)
    return {"total": total, "apps": apps, "cache": max(0, min(cache, total - apps - free)), "free": free,
            "available": avail, "swapTotal": kb.get("SwapTotal", 0),
            "swapUsed": max(0, kb.get("SwapTotal", 0) - kb.get("SwapFree", 0))}


def parse_net(text):
    """/proc/net/dev -> (rx bytes, tx bytes, busiest interface) over real interfaces."""
    rx = tx = 0
    best, best_n = "", -1
    for line in text.splitlines()[2:]:
        if ":" not in line:
            continue
        name, rest = line.split(":", 1)
        name = name.strip()
        if VIRTUAL_NET.match(name):
            continue
        f = rest.split()
        r, t = int(f[0]), int(f[8])
        rx += r
        tx += t
        if r + t > best_n:
            best, best_n = name, r + t
    return rx, tx, best


def parse_diskstats(text):
    """/proc/diskstats -> (bytes read, bytes written) over whole disks (not partitions)."""
    rd = wr = 0
    for line in text.splitlines():
        f = line.split()
        if len(f) >= 10 and WHOLE_DISK.match(f[2]):
            rd += int(f[5]) * 512
            wr += int(f[9]) * 512
    return rd, wr


def battery_info(cap, status, full, design, now_charge, current, voltage):
    """Charge %, status, health % (capacity left of new), watts, minutes to empty or to full."""
    if cap is None:
        return None
    health = round(100 * full / design) if full and design else None
    watts = round(current * voltage / 1e12, 1) if current and voltage else None
    minutes = None
    if current and current > 0 and now_charge is not None:
        if status == "Discharging":
            minutes = round(now_charge / current * 60)
        elif status == "Charging" and full:
            minutes = round(max(0, full - now_charge) / current * 60)
    return {"pct": round(cap), "status": status or "Unknown", "health": health, "watts": watts, "minutes": minutes}


def record_step(state, snap, now):
    """One history point from a snapshot {cpu:(idle,total), rx, tx, memUsedPct}; returns the new state."""
    state = dict(state or {})
    points = [p for p in state.get("points", []) if now - p.get("t", 0) <= KEEP_S]
    day = dt.datetime.fromtimestamp(now).strftime("%Y-%m-%d")
    today = state.get("today") if state.get("day") == day else None
    today = dict(today or {"rx": 0, "tx": 0})
    last = state.get("last")
    if last and 0 <= now - last["t"] < MIN_GAP_S:   # run twice in a row: keep the older baseline
        state["points"] = points
        return state
    if last and 0 < now - last["t"] <= MAX_GAP_S:
        span = now - last["t"]
        d_rx, d_tx = snap["rx"] - last["rx"], snap["tx"] - last["tx"]
        if d_rx >= 0 and d_tx >= 0:      # counters restart after a reboot
            today["rx"] += d_rx
            today["tx"] += d_tx
            points.append({"t": round(now), "cpu": round(100 * busy(tuple(last["cpu"]), snap["cpu"]), 1),
                           "mem": round(snap["memUsedPct"], 1),
                           "down": round(d_rx / span), "up": round(d_tx / span)})
    state.update({"points": points, "day": day, "today": today,
                  "last": {"t": now, "cpu": list(snap["cpu"]), "rx": snap["rx"], "tx": snap["tx"]}})
    return state


def top_apps(prev, now, interval, cores, limit=3):
    """Busiest apps between two {pid: (name, ticks)} samples, as [{name, pct}] (% of the whole CPU)."""
    hz = os.sysconf("SC_CLK_TCK") if hasattr(os, "sysconf") else 100
    by_name = {}
    for pid, (name, ticks) in now.items():
        if pid in prev and prev[pid][0] == name:
            d = ticks - prev[pid][1]
            if d > 0:
                by_name[name] = by_name.get(name, 0) + d
    scale = 100.0 / (hz * interval * max(1, cores))
    rows = sorted(({"name": n, "pct": round(v * scale, 1)} for n, v in by_name.items()), key=lambda r: -r["pct"])
    return [r for r in rows if r["pct"] >= 0.1][:limit]


# ---- the machine ------------------------------------------------------------------------------------
def proc_ticks():
    out = {}
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        s = read("/proc/%s/stat" % d)
        if not s:
            continue
        r = s.rfind(")")
        name = s[s.find("(") + 1:r]
        f = s[r + 2:].split()
        try:
            out[d] = (name, int(f[11]) + int(f[12]))
        except (IndexError, ValueError):
            pass
    return out


def proc_memory(limit=3):
    by_name = {}
    page = os.sysconf("SC_PAGE_SIZE")
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        st = read("/proc/%s/statm" % d).split()
        name = read("/proc/%s/comm" % d)
        if len(st) > 1 and name:
            by_name[name] = by_name.get(name, 0) + int(st[1]) * page
    rows = sorted(({"name": n, "bytes": b} for n, b in by_name.items()), key=lambda r: -r["bytes"])
    return rows[:limit]


def sensors():
    temps, fans = [], []
    for h in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
        chip = read(h + "/name")
        for t in sorted(glob.glob(h + "/temp*_input")):
            c = num(t)
            if c is None or c <= 0:
                continue
            label = read(t.replace("_input", "_label")) or chip
            temps.append({"chip": chip, "label": label, "c": round(c / 1000, 1)})
        for fpath in sorted(glob.glob(h + "/fan*_input")):
            rpm = num(fpath)
            if rpm is None:
                continue
            mx = num(fpath.replace("_input", "_max"))
            label = read(fpath.replace("_input", "_label")) or chip
            fans.append({"chip": chip, "label": label, "rpm": round(rpm), "max": round(mx) if mx else None})
    return temps, fans


def cpu_temp(temps):
    for want in ("Package id 0", "Tctl", "Tdie", "CPU"):
        for t in temps:
            if t["label"].startswith(want):
                return t["c"]
    for t in temps:
        if t["chip"] in ("coretemp", "k10temp", "zenpower"):
            return t["c"]
    return None


def cpu_ghz():
    vals = [num(p) for p in glob.glob("/sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq")]
    vals = [v for v in vals if v]
    return round(sum(vals) / len(vals) / 1e6, 2) if vals else None


def gpu():
    for card in sorted(glob.glob("/sys/class/drm/card[0-9]")):
        dev = card + "/device"
        busy_pct = num(dev + "/gpu_busy_percent")
        cur = num(card + "/gt_cur_freq_mhz")
        mx = num(card + "/gt_RP0_freq_mhz") or num(card + "/gt_max_freq_mhz")
        if busy_pct is not None:
            return {"pct": busy_pct, "mhz": None, "maxMhz": None, "kind": "busy"}
        if cur is not None:
            return {"pct": round(100 * cur / mx) if mx else None, "mhz": round(cur), "maxMhz": round(mx) if mx else None,
                    "kind": "clock"}
    return None


def battery():
    for b in sorted(glob.glob("/sys/class/power_supply/BAT*")):
        def n(name):
            v = num(b + "/" + name)
            if v is None:
                v = num(b + "/" + name.replace("charge", "energy"))
            return v
        current = num(b + "/current_now")
        if current is None and num(b + "/power_now") is not None:
            # energy-based batteries report power (uW) and energy (uWh): treat as current at 1 V
            current, voltage = num(b + "/power_now"), 1e6
        else:
            voltage = num(b + "/voltage_now")
        return battery_info(num(b + "/capacity"), read(b + "/status"), n("charge_full"), n("charge_full_design"),
                            n("charge_now"), current, voltage)
    return None


def disk_space():
    try:
        s = os.statvfs("/")
        total = s.f_blocks * s.f_frsize
        return total, total - s.f_bavail * s.f_frsize
    except OSError:
        return 0, 0


def live(interval):
    cpu0 = parse_cpu(read("/proc/stat"))
    net0 = parse_net(read("/proc/net/dev"))
    dsk0 = parse_diskstats(read("/proc/diskstats"))
    procs0 = proc_ticks()
    t0 = time.monotonic()
    tick = 0
    top_cpu, top_mem = [], []
    temps, fans = sensors()
    first = True
    while True:
        # the first reading comes quickly (the card opens onto the cache and refreshes it at once)
        time.sleep(min(interval, FIRST_S) if first else interval)
        first = False
        t1 = time.monotonic()
        span = max(0.1, t1 - t0)
        cpu1 = parse_cpu(read("/proc/stat"))
        net1 = parse_net(read("/proc/net/dev"))
        dsk1 = parse_diskstats(read("/proc/diskstats"))
        cores = [busy(a, b) for a, b in zip(cpu0["cores"], cpu1["cores"])]
        if tick % 2 == 0:
            temps, fans = sensors()
        if tick % 2 == 0:
            procs1 = proc_ticks()
            top_cpu = top_apps(procs0, procs1, span * (2 if tick else 1), len(cores))
            procs0 = procs1
        if tick % 4 == 0:
            top_mem = proc_memory()
        mem = parse_meminfo(read("/proc/meminfo"))
        total, used = disk_space()
        uptime = float(read("/proc/uptime", "0 0").split()[0])
        load = [float(x) for x in read("/proc/loadavg", "0 0 0").split()[:3]]
        out = {
            "t": round(time.time(), 1),
            "cpu": {"pct": round(100 * busy(cpu0["all"], cpu1["all"]), 1), "cores": [round(100 * c) for c in cores],
                    "ghz": cpu_ghz(), "temp": cpu_temp(temps), "top": top_cpu},
            "mem": dict(mem, top=top_mem),
            "disk": {"total": total, "used": used, "read": round((dsk1[0] - dsk0[0]) / span),
                     "write": round((dsk1[1] - dsk0[1]) / span)},
            "gpu": gpu(),
            "net": {"down": max(0, round((net1[0] - net0[0]) / span)), "up": max(0, round((net1[1] - net0[1]) / span)),
                    "iface": net1[2]},
            "temps": temps, "fans": fans, "battery": battery(), "uptime": round(uptime), "load": load,
        }
        print(json.dumps(out), flush=True)
        cpu0, net0, dsk0, t0 = cpu1, net1, dsk1, t1
        tick += 1


def record():
    try:
        with open(HISTORY) as f:
            state = json.load(f)
    except (OSError, ValueError):
        state = {}
    rx, tx, _ = parse_net(read("/proc/net/dev"))
    mem = parse_meminfo(read("/proc/meminfo"))
    snap = {"cpu": parse_cpu(read("/proc/stat"))["all"], "rx": rx, "tx": tx,
            "memUsedPct": 100 * mem["apps"] / mem["total"] if mem["total"] else 0}
    state = record_step(state, snap, time.time())
    os.makedirs(os.path.dirname(HISTORY), exist_ok=True)
    tmp = HISTORY + ".tmp"
    with open(tmp, "w") as f:
        json.dump(state, f, separators=(",", ":"))
    os.replace(tmp, HISTORY)


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else "live"
    if mode == "record":
        record()
    else:
        try:
            live(float(sys.argv[2]) if len(sys.argv) > 2 else 1.5)
        except (KeyboardInterrupt, BrokenPipeError):
            try:   # the card closed the pipe: leave quietly
                os.dup2(os.open(os.devnull, os.O_WRONLY), sys.stdout.fileno())
            except OSError:
                pass
