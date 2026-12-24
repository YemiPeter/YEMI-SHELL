"""scripts/stats-probe.py: parsing /proc and /sys, the battery sums and the history recorder."""
import importlib.util
import pathlib
import unittest

_p = pathlib.Path(__file__).resolve().parent.parent / "scripts" / "stats-probe.py"
_spec = importlib.util.spec_from_file_location("stats_probe", _p)
sp = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(sp)

STAT = """cpu  100 0 100 700 100 0 0 0 0 0
cpu0 50 0 50 350 50 0 0 0 0 0
cpu1 50 0 50 350 50 0 0 0 0 0
intr 1 2 3
"""
MEM = """MemTotal:       16000000 kB
MemFree:         2000000 kB
MemAvailable:    6000000 kB
Buffers:          500000 kB
Cached:          3500000 kB
SwapCached:            0 kB
Shmem:            500000 kB
SReclaimable:     500000 kB
SwapTotal:       8000000 kB
SwapFree:        6000000 kB
"""
NET = """Inter-|   Receive                                                |  Transmit
 face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
    lo: 9999 1 0 0 0 0 0 0 9999 1 0 0 0 0 0 0
 wlan0: 1000 1 0 0 0 0 0 0 400 1 0 0 0 0 0 0
docker0: 5000 1 0 0 0 0 0 0 5000 1 0 0 0 0 0 0
  eth0: 200 1 0 0 0 0 0 0 100 1 0 0 0 0 0 0
"""
DISK = """ 259 0 nvme0n1 10 0 100 0 20 0 200 0 0 0 0
 259 1 nvme0n1p1 5 0 50 0 10 0 100 0 0 0 0
   8 0 sda 1 0 4 0 1 0 8 0 0 0 0
   7 0 loop0 1 0 999 0 1 0 999 0 0 0 0
"""


class Parse(unittest.TestCase):
    def test_cpu(self):
        c = sp.parse_cpu(STAT)
        self.assertEqual(c["all"], (800, 1000))
        self.assertEqual(len(c["cores"]), 2)
        self.assertAlmostEqual(sp.busy((800, 1000), (850, 1100)), 0.5)
        self.assertEqual(sp.busy((800, 1000), (800, 1000)), 0.0)

    def test_memory_split(self):
        m = sp.parse_meminfo(MEM)
        self.assertEqual(m["total"], 16000000 * 1024)
        self.assertEqual(m["apps"], 10000000 * 1024)       # total - available
        self.assertEqual(m["cache"], 4000000 * 1024)       # buffers + cached + reclaimable - shmem
        self.assertEqual(m["free"], 2000000 * 1024)
        self.assertEqual(m["swapUsed"], 2000000 * 1024)
        self.assertLessEqual(m["apps"] + m["cache"] + m["free"], m["total"])

    def test_net_skips_virtual(self):
        self.assertEqual(sp.parse_net(NET), (1200, 500, "wlan0"))

    def test_disk_whole_disks_only(self):
        self.assertEqual(sp.parse_diskstats(DISK), ((100 + 4) * 512, (200 + 8) * 512))


class Battery(unittest.TestCase):
    def test_discharging(self):
        b = sp.battery_info(50, "Discharging", 4000000, 5000000, 2000000, 1000000, 12000000)
        self.assertEqual(b["health"], 80)
        self.assertEqual(b["watts"], 12.0)
        self.assertEqual(b["minutes"], 120)

    def test_charging_and_missing(self):
        b = sp.battery_info(50, "Charging", 4000000, None, 2000000, 2000000, 12000000)
        self.assertIsNone(b["health"])
        self.assertEqual(b["minutes"], 60)
        self.assertIsNone(sp.battery_info(None, "", 0, 0, 0, 0, 0))
        self.assertIsNone(sp.battery_info(80, "Full", 1, 1, 1, 0, 0)["minutes"])


class Record(unittest.TestCase):
    T0 = 1798000000.0   # 2026-12-23

    def snap(self, idle, total, rx, tx, mem=40.0):
        return {"cpu": (idle, total), "rx": rx, "tx": tx, "memUsedPct": mem}

    def test_first_run_saves_only_the_baseline(self):
        s = sp.record_step({}, self.snap(800, 1000, 100, 50), self.T0)
        self.assertEqual(s["points"], [])
        self.assertEqual(s["today"], {"rx": 0, "tx": 0})

    def test_a_point_a_minute_and_today_total(self):
        s = sp.record_step({}, self.snap(800, 1000, 100, 50), self.T0)
        s = sp.record_step(s, self.snap(830, 1100, 6100, 650), self.T0 + 60)
        self.assertEqual(len(s["points"]), 1)
        p = s["points"][0]
        self.assertEqual(p["cpu"], 70.0)
        self.assertEqual(p["down"], 100)
        self.assertEqual(p["up"], 10)
        self.assertEqual(s["today"], {"rx": 6000, "tx": 600})

    def test_runs_seconds_apart_are_ignored(self):
        s = sp.record_step({}, self.snap(800, 1000, 100, 50), self.T0)
        s2 = sp.record_step(s, self.snap(801, 1001, 200, 60), self.T0 + 2)
        self.assertEqual(s2["points"], [])
        self.assertEqual(s2["last"]["t"], self.T0)

    def test_reboot_and_long_gap_restart_the_deltas(self):
        s = sp.record_step({}, self.snap(800, 1000, 9000, 9000), self.T0)
        s = sp.record_step(s, self.snap(830, 1100, 10, 10), self.T0 + 60)      # counters reset
        self.assertEqual(s["points"], [])
        s = sp.record_step(s, self.snap(900, 1300, 20, 20), self.T0 + 60 + 3600)  # asleep an hour
        self.assertEqual(s["points"], [])

    def test_keeps_24_hours_and_a_new_day_resets_today(self):
        old = {"t": self.T0 - sp.KEEP_S - 5, "cpu": 1, "mem": 1, "down": 1, "up": 1}
        s = sp.record_step({"points": [old], "day": "1999-01-01", "today": {"rx": 5, "tx": 5}},
                           self.snap(800, 1000, 1, 1), self.T0)
        self.assertEqual(s["points"], [])
        self.assertEqual(s["today"], {"rx": 0, "tx": 0})


class TopApps(unittest.TestCase):
    def test_busiest_by_name(self):
        prev = {"1": ("firefox", 100), "2": ("firefox", 50), "3": ("kitty", 10), "4": ("gone", 5)}
        now = {"1": ("firefox", 200), "2": ("firefox", 100), "3": ("kitty", 12), "5": ("new", 999)}
        hz = sp.os.sysconf("SC_CLK_TCK")
        rows = sp.top_apps(prev, now, 1.0, 1)
        self.assertEqual(rows[0]["name"], "firefox")
        self.assertAlmostEqual(rows[0]["pct"], round(150 * 100 / hz, 1))
        self.assertEqual([r["name"] for r in rows], ["firefox", "kitty"])


if __name__ == "__main__":
    unittest.main()
