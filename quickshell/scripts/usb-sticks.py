#!/usr/bin/env python3
"""YEMI-Shell: USB sticks and drives plugged in, for the island (qi/yemi/notchshow, design 36).
  usb-sticks.py watch        one JSON line with the list now, and again whenever it changes (udevadm says when; nothing is polled)
  usb-sticks.py open DEV     mounts it when needed and opens its folder
  usb-sticks.py eject DEV    unmounts it and turns it off; exit code 0 when it can be pulled out
A stick: {"dev": "/dev/sdb1", "name": "KINGSTON", "size": 32000000000, "used": 1200 or -1 (not known), "mount": "/run/media/..." or ""}
Only udisksctl and lsblk are used, as the person, never as root."""
import json, os, select, subprocess, sys

COLUMNS = "PATH,LABEL,SIZE,RM,HOTPLUG,TRAN,MOUNTPOINT,FSUSED,FSTYPE,MODEL,TYPE"


def flat(devices, disk=None):
    for d in devices or []:
        top = disk or d
        yield d, top
        yield from flat(d.get("children"), top)


def number(value, other=-1):
    try:
        return int(value)
    except (TypeError, ValueError):
        return other


def sticks(tree):
    """The parts of USB disks that hold files; of a disk with several, the largest."""
    best = {}
    for part, disk in flat(tree.get("blockdevices")):
        if disk.get("tran") != "usb" or not part.get("fstype") or part.get("fstype") in ("swap", "crypto_LUKS"):
            continue
        size = number(part.get("size"), 0)
        name = (part.get("label") or disk.get("model") or "USB stick").strip()
        item = {"dev": part["path"], "disk": disk["path"], "name": name, "size": size, "used": number(part.get("fsused")), "mount": part.get("mountpoint") or ""}
        if disk["path"] not in best or best[disk["path"]]["size"] < size:
            best[disk["path"]] = item
    return sorted(best.values(), key=lambda s: s["dev"])


def read():
    out = subprocess.run(["lsblk", "-J", "-b", "-o", COLUMNS], capture_output=True, text=True).stdout
    try:
        return sticks(json.loads(out))
    except ValueError:
        return []


def watch():
    last = None

    def tell():
        nonlocal last
        now = read()
        if now != last:
            last = now
            print(json.dumps(now), flush=True)

    tell()
    events = subprocess.Popen(["udevadm", "monitor", "--udev", "--subsystem-match=block"], stdout=subprocess.PIPE)
    fd = events.stdout.fileno()
    try:
        while os.read(fd, 65536):
            while select.select([fd], [], [], 0.7)[0]:      # a stick speaks several times when it comes: wait until it is done
                if not os.read(fd, 65536):
                    return
            tell()
    finally:
        events.terminate()


def find(dev):
    return next((s for s in read() if s["dev"] == dev), None)


def main(argv):
    if argv[:1] == ["watch"]:
        return watch()
    if len(argv) == 2 and argv[0] in ("open", "eject"):
        stick = find(argv[1])
        if not stick:
            return 1
        if argv[0] == "open":
            if not stick["mount"]:
                subprocess.run(["udisksctl", "mount", "-b", stick["dev"]], stdout=subprocess.DEVNULL)
                stick = find(argv[1]) or stick
            if not stick["mount"]:
                return 1
            return subprocess.run([os.path.join(os.path.dirname(os.path.abspath(__file__)), "open-with.py"), stick["mount"]]).returncode
        if stick["mount"] and subprocess.run(["udisksctl", "unmount", "-b", stick["dev"]], stdout=subprocess.DEVNULL).returncode:
            return 1
        return subprocess.run(["udisksctl", "power-off", "-b", stick["disk"]], stdout=subprocess.DEVNULL).returncode
    print(__doc__, file=sys.stderr)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
