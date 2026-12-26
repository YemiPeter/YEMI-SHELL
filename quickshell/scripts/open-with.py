#!/usr/bin/env python3
"""YEMI-Shell: open files in their own apps (owner, 2026-12-26: files opened in Firefox, because the system's
defaults pointed at a browser or an IDE). Picks the app by the file's kind and the desktop family:

  family  GNOME or KDE apps first. Flags.appFamily ("auto" by default, or "gnome" / "kde"): auto follows the
          desktop you are in (KDE Plasma -> KDE, GNOME -> GNOME); on Hyprland, Niri and the rest it takes GNOME
          when any GNOME app is installed (the owner's choice), else KDE.
  order   the chosen family's apps, then the other family's, then the common ones, then xdg-open.
  videos  VLC first wherever it is installed (also as a Flatpak), then GNOME Videos / KDE Haruna, then mpv.

  open-with.py FILE...          open each file (or folder) in its app
  open-with.py --reveal FILE    show the file selected in the file manager (Files / Dolphin)
  open-with.py --dry-run ...    print the command instead of running it (tests)

Web links go to xdg-open (the browser is the right app for them). Tested in quickshell/tests/test_open_with.py."""
import json
import mimetypes
import os
import shutil
import subprocess
import sys
from pathlib import Path
from urllib.parse import unquote, urlparse

# Each entry: a command on PATH, or "flatpak:<app id>".
APPS = {
    "image":   {"gnome": ["loupe", "eog"], "kde": ["gwenview"], "any": ["xnview", "flatpak:com.xnview.XnViewMP"]},
    "video":   {"first": ["vlc", "flatpak:org.videolan.VLC"], "gnome": ["showtime", "totem", "celluloid"],
                "kde": ["haruna", "dragon"], "any": ["mpv"]},
    "audio":   {"gnome": ["decibels", "rhythmbox"], "kde": ["elisa"], "any": ["vlc", "flatpak:org.videolan.VLC", "mpv"]},
    "pdf":     {"gnome": ["papers", "evince"], "kde": ["okular"], "any": []},
    "text":    {"gnome": ["gnome-text-editor", "gedit"], "kde": ["kate", "kwrite"], "any": []},
    "archive": {"gnome": ["file-roller"], "kde": ["ark"], "any": []},
    "folder":  {"gnome": ["nautilus"], "kde": ["dolphin"], "any": ["thunar", "nemo"]},
}
TEXT_EXT = {".md", ".txt", ".json", ".qml", ".js", ".py", ".sh", ".toml", ".yaml", ".yml", ".ini", ".conf", ".css",
            ".html", ".c", ".cpp", ".h", ".rs", ".go", ".lua", ".log", ".csv", ".xml", ".fish", ".kdl"}
ARCHIVE_EXT = {".zip", ".tar", ".gz", ".tgz", ".xz", ".zst", ".bz2", ".7z", ".rar"}


def path_of(arg):
    if arg.startswith("file://"):
        return Path(unquote(urlparse(arg).path))
    return Path(arg).expanduser()


def kind(path):
    if path.is_dir():
        return "folder"
    ext = path.suffix.lower()
    if ext in ARCHIVE_EXT or path.name.lower().endswith((".tar.gz", ".tar.xz", ".tar.zst")):
        return "archive"
    if ext == ".pdf":
        return "pdf"
    if ext in TEXT_EXT:
        return "text"
    mime = mimetypes.guess_type(path.name)[0] or ""
    for k in ("image", "video", "audio"):
        if mime.startswith(k + "/"):
            return k
    if mime.startswith("text/"):
        return "text"
    return "other"


def installed(app, which=shutil.which, flatpaks=None):
    if app.startswith("flatpak:"):
        return app[8:] in (flatpaks if flatpaks is not None else flatpak_apps())
    return which(app) is not None


_flatpaks = None


def flatpak_apps():
    global _flatpaks
    if _flatpaks is None:
        try:
            out = subprocess.run(["flatpak", "list", "--app", "--columns=application"], capture_output=True, text=True, timeout=5).stdout
            _flatpaks = set(out.split())
        except (OSError, subprocess.SubprocessError):
            _flatpaks = set()
    return _flatpaks


def flag_family(env):
    state = Path(env.get("XDG_STATE_HOME") or Path(env.get("HOME", "~")).expanduser() / ".local/state")
    try:
        v = json.loads((state / "quickshell/flags.json").read_text()).get("appFamily", "auto")
    except (OSError, ValueError):
        v = "auto"
    return v if v in ("gnome", "kde") else "auto"


def family(env, which=shutil.which, flatpaks=None, chosen=None):
    """gnome or kde: the setting, else the desktop you are in, else GNOME if any GNOME app is installed."""
    chosen = chosen or flag_family(env)
    if chosen in ("gnome", "kde"):
        return chosen
    desk = (env.get("XDG_CURRENT_DESKTOP", "") + ":" + env.get("DESKTOP_SESSION", "")).lower()
    if "kde" in desk or "plasma" in desk:
        return "kde"
    if "gnome" in desk:
        return "gnome"
    for k in APPS:
        if any(installed(a, which, flatpaks) for a in APPS[k]["gnome"]):
            return "gnome"
    return "kde"


def candidates(k, fam):
    lists = APPS.get(k)
    if not lists:
        return []
    other = "kde" if fam == "gnome" else "gnome"
    return lists.get("first", []) + lists[fam] + lists[other] + lists.get("any", [])


def command(app, target):
    if app.startswith("flatpak:"):
        return ["flatpak", "run", app[8:], target]
    return [app, target]


def plan(arg, env, which=shutil.which, flatpaks=None, chosen=None, reveal=False):
    """The command that opens one file (or reveals it in the file manager)."""
    if arg.startswith(("http://", "https://", "mailto:")):
        return ["xdg-open", arg]
    p = path_of(arg)
    fam = family(env, which, flatpaks, chosen)
    k = "folder" if reveal else kind(p)
    if k == "other":            # no app of its own: show it in the file manager
        reveal, k = True, "folder"
    for app in candidates(k, fam):
        if installed(app, which, flatpaks):
            if reveal and not p.is_dir():
                if app in ("nautilus", "dolphin"):
                    return [app, "--select", str(p)]
                return command(app, str(p.parent))
            return command(app, str(p))
    return ["xdg-open", str(p.parent if reveal and not p.is_dir() else p)]


def main(argv):
    dry = "--dry-run" in argv
    reveal = "--reveal" in argv
    files = [a for a in argv if a not in ("--dry-run", "--reveal")]
    for f in files:
        cmd = plan(f, os.environ, reveal=reveal)
        if dry:
            print(" ".join(cmd))
        else:
            subprocess.Popen(cmd, stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    return 0 if files else 2


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
