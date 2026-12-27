#!/usr/bin/env python3
"""YEMI-Shell: what is in progress on this computer, for the resting island (qi/services/Progress.qml).

Prints one JSON line, a list of jobs, each time it changes. It only looks, never touches anything:
- downloads: the unfinished files a browser keeps in the Downloads folder. Only the size so far is known.
- copies: cp, mv, rsync and the file managers. Linux tells how far into a file a program has read
  (/proc/PID/fdinfo), so this is a true percentage of the file being copied now. Files over 20 MB only,
  and only this user's programs.
- updates: pacman (paru and yay too) while it fetches or installs: how many packages are done.
"""
import json, os, re, sys, time

PROC = os.environ.get("PROC", "/proc")
DOWNLOADS = os.environ.get("DOWNLOADS", os.path.expanduser("~/Downloads"))
LOCK = os.environ.get("PACMAN_LOCK", "/var/lib/pacman/db.lck")
LOG = os.environ.get("PACMAN_LOG", "/var/log/pacman.log")
CACHE = os.environ.get("PACMAN_CACHE", "/var/cache/pacman/pkg")
UNFINISHED = (".part", ".crdownload", ".partial")
STALE = 30                 # seconds without a new byte: paused or left behind
BIG = 20 * 1024 * 1024
COPIERS = ("cp", "mv", "rsync")
MANAGERS = ("kioworker", "dolphin", "nautilus", "thunar", "pcmanfm", "nemo")


def download_name(name):
    if name.startswith("Unconfirmed "):
        return ""
    base = name[:name.rindex(".")]
    return re.sub(r"\.[A-Za-z0-9_-]{8}(?=\.[^.]+$)", "", base)      # Firefox: film.AbCd1234.mp4.part


def downloads(folder=None, now=None):
    now = now or time.time()
    out = []
    try:
        entries = list(os.scandir(folder or DOWNLOADS))
    except OSError:
        return out
    for e in entries:
        try:
            if e.name.endswith(UNFINISHED) and e.is_file(follow_symlinks=False):
                st = e.stat(follow_symlinks=False)
                if now - st.st_mtime < STALE:
                    out.append({"src": "download", "name": download_name(e.name), "part": -1, "bytes": st.st_size})
        except OSError:
            pass
    return sorted(out, key=lambda j: -j["bytes"])


def read(path):
    with open(path) as f:
        return f.read()


def open_files(base):
    """(path, size, position, access mode) of each regular file a program has open."""
    for fd in os.listdir(base + "/fd"):
        try:
            path = os.readlink("%s/fd/%s" % (base, fd))
            if not path.startswith("/") or path.startswith(("/dev/", "/proc/", "/sys/")) or not os.path.isfile(path):
                continue
            info = dict(l.split(":", 1) for l in read("%s/fdinfo/%s" % (base, fd)).splitlines() if ":" in l)
            yield path, os.path.getsize(path), int(info["pos"]), int(info["flags"], 8) & 3
        except (OSError, ValueError, KeyError):
            pass


def copies(proc=None):
    proc = proc or PROC
    out = []
    for pid in os.listdir(proc):
        if not pid.isdigit():
            continue
        try:
            comm = read("%s/%s/comm" % (proc, pid)).strip()
            manager = comm.lower().startswith(MANAGERS)
            if comm not in COPIERS and not manager:
                continue
            files = list(open_files("%s/%s" % (proc, pid)))
        except OSError:
            continue
        written = [os.path.basename(f[0]) for f in files if f[3] != 0]
        for path, size, pos, mode in files:
            name = os.path.basename(path)
            if mode != 0 or size < BIG or pos <= 0:
                continue
            if manager and not any(w.startswith(name) for w in written):
                continue                                     # a manager only reading a file (a thumbnail)
            if comm in ("cp", "mv") and not written:
                continue
            out.append({"src": "copy", "name": name, "part": round(min(1, pos / size), 2), "bytes": pos})
    return sorted(out, key=lambda j: -j["bytes"])


def updates():
    try:
        since = os.stat(LOCK).st_mtime
    except OSError:
        return []
    try:
        with open(LOG, "rb") as f:
            f.seek(max(0, os.fstat(f.fileno()).st_size - 512 * 1024))
            tail = f.read().decode("utf-8", "replace")
    except OSError:
        tail = ""
    start, end = tail.rfind("[ALPM] transaction started"), tail.rfind("[ALPM] transaction completed")
    if start >= 0 and start > end:
        n = len(re.findall(r"\[ALPM\] (?:upgraded|installed|reinstalled|downgraded|removed) ", tail[start:]))
        return [{"src": "update", "name": "Installing updates", "part": -1, "bytes": 0, "count": n}]
    try:
        n = sum(1 for e in os.scandir(CACHE) if ".pkg.tar" in e.name and not e.name.endswith((".sig", ".part")) and e.stat().st_ctime >= since)
    except OSError:
        n = 0
    # with nothing fetched yet pacman may only be waiting for a yes
    return [{"src": "update", "name": "Fetching updates", "part": -1, "bytes": 0, "count": n}] if n else []


def jobs():
    return copies() + downloads() + updates()


def main():
    parent, last = os.getppid(), None
    while os.getppid() == parent:                            # never outlive the shell
        now = jobs()
        if now != last:
            print(json.dumps(now), flush=True)
            last = now
        time.sleep(1 if now else 3)


if __name__ == "__main__":
    try:
        if "--once" in sys.argv:
            print(json.dumps(jobs()))
        else:
            main()
    except (KeyboardInterrupt, BrokenPipeError):
        pass
