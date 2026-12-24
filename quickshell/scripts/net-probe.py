#!/usr/bin/env python3
"""YEMI-Shell: the island's Wi-Fi strip reads the network here (owner, 2026-12-24). One JSON line:

  {"connectivity": "full" | "limited" | "portal" | "none" | "unknown",   (NetworkManager's own check)
   "wifi": {"device", "ssid", "signal" 0-100, "freq" MHz, "band" "2.4 GHz" | "5 GHz" | "6 GHz"} | null,
   "metered": true | false,                                                 (a phone hotspot or mobile data)
   "wired": {"device", "speed" Mb/s or -1} | null}

Asks nmcli only (no root, starts nothing). Pure parsing is tested in tests/test_net_probe.py.
"""
import json
import subprocess
import sys


def run(args):
    try:
        return subprocess.run(args, capture_output=True, text=True, timeout=6).stdout
    except (OSError, subprocess.SubprocessError):
        return ""


def split_terse(line):
    """nmcli -t fields: ':' separated, '\\:' is a literal colon."""
    out, cur, i = [], "", 0
    while i < len(line):
        c = line[i]
        if c == "\\" and i + 1 < len(line):
            cur += line[i + 1]
            i += 2
            continue
        if c == ":":
            out.append(cur)
            cur = ""
        else:
            cur += c
        i += 1
    out.append(cur)
    return out


def band(freq):
    if not freq:
        return ""
    return "6 GHz" if freq >= 5925 else "5 GHz" if freq >= 4900 else "2.4 GHz"


def parse_devices(text):
    """`nmcli -t -f DEVICE,TYPE,STATE dev` -> (wifi device or "", wired device or "") that are connected."""
    wifi = wired = ""
    for line in text.splitlines():
        f = split_terse(line)
        if len(f) >= 3 and f[2].startswith("connected") and not f[2].startswith("connected (externally)"):
            if f[1] == "wifi" and not wifi:
                wifi = f[0]
            elif f[1] == "ethernet" and not wired:
                wired = f[0]
    return wifi, wired


def parse_active(text):
    """`nmcli -t -f ACTIVE,FREQ,SIGNAL,SSID dev wifi list --rescan no` -> the active network or None."""
    for line in text.splitlines():
        f = split_terse(line)
        if len(f) >= 4 and f[0] == "yes":
            try:
                freq = int(f[1].split()[0])
            except (ValueError, IndexError):
                freq = 0
            try:
                sig = int(f[2])
            except ValueError:
                sig = 0
            return {"ssid": f[3], "signal": max(0, min(100, sig)), "freq": freq, "band": band(freq)}
    return None


def parse_metered(text):
    return text.strip().lower().startswith("yes")


def parse_connectivity(text):
    v = text.strip().lower()
    return v if v in ("full", "limited", "portal", "none") else "unknown"


def wired_speed(dev):
    try:
        with open("/sys/class/net/%s/speed" % dev) as f:
            v = int(f.read().strip())
            return v if v > 0 else -1
    except (OSError, ValueError):
        return -1


def main(check):
    wifi_dev, wired_dev = parse_devices(run(["nmcli", "-t", "-f", "DEVICE,TYPE,STATE", "dev"]))
    out = {"connectivity": parse_connectivity(run(["nmcli", "-t", "-g", "CONNECTIVITY", "networking", "connectivity"]
                                                  + (["check"] if check else []))),
           "wifi": None, "metered": False, "wired": None}
    if wifi_dev:
        act = parse_active(run(["nmcli", "-t", "-f", "ACTIVE,FREQ,SIGNAL,SSID", "dev", "wifi", "list", "--rescan", "no"]))
        if act:
            act["device"] = wifi_dev
            out["wifi"] = act
        out["metered"] = parse_metered(run(["nmcli", "-g", "GENERAL.METERED", "dev", "show", wifi_dev]))
    if wired_dev:
        out["wired"] = {"device": wired_dev, "speed": wired_speed(wired_dev)}
    return out


if __name__ == "__main__":
    print(json.dumps(main("--check" in sys.argv)))
