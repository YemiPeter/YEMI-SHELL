#!/usr/bin/env python3
"""Tell the island that a long terminal command ended (called by fish/conf.d/yemi-island.fish).

usage: cmd-done.py <exit code> <seconds> <shell pid>   (the command line comes on stdin)

Sends only the command's name and, for tools like git or cargo, its subcommand. Programs you sit inside are left out.
Returns at once: the work is done in a detached child, so the prompt never waits.
"""
import json
import os
import re
import shlex
import subprocess
import sys

# You are in these, not waiting for them.
INSIDE = set("""vi vim nvim nano micro emacs hx helix kak less more most man bat top htop btop nvtop atop ssh mosh tmux zellij screen
bash zsh fish sh nu su claude codex opencode gemini aider lazygit lazydocker tig ranger yazi nnn lf mc fzf watch journalctl tail
python python3 ipython node bun deno psql mysql sqlite3 redis-cli mpv vlc cava ncmpcpp spotify_player qs quickshell""".split())
# These are interactive only when started bare: `python build.py` is work to wait for.
BARE_ONLY = set("python python3 ipython node bun deno bash zsh fish sh nu".split())
# Tools whose second word says what they did.
SUBCOMMANDS = set("""git cargo npm pnpm yarn bun go docker podman pip pip3 uv poetry flatpak systemctl gh rustup dotnet gradle mvn
terraform kubectl nix cmake""".split())
PREFIX = set("sudo doas time command nice ionice env nohup exec builtin".split())


def name(line):
    """The words to show, or "" when the island should stay quiet."""
    try:
        words = shlex.split(line, comments=True)
    except ValueError:
        words = line.split()
    while words and (words[0] in PREFIX or words[0].startswith("-") or re.match(r"^\w+=", words[0])):
        words.pop(0)
    if not words:
        return ""
    prog = os.path.basename(words[0].rstrip(";"))
    if not re.fullmatch(r"[\w.+-]{1,40}", prog):
        return ""
    if prog in INSIDE and not (prog in BARE_ONLY and len(words) > 1):
        return ""
    if prog in SUBCOMMANDS and len(words) > 1 and re.fullmatch(r"[a-z][a-z-]{1,15}", words[1]):
        return prog + " " + words[1]
    return prog


def parents(pid):
    out = []
    while pid > 1 and pid not in out:
        out.append(pid)
        try:
            with open("/proc/%d/stat" % pid) as f:
                pid = int(f.read().rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            break
    return out


def window(clients, pids):
    """The terminal's window: of the windows owned by a parent of the shell, the one used last."""
    mine = [c for c in clients if c.get("pid") in pids]
    return min(mine, key=lambda c: c.get("focusHistoryID", 999))["address"] if mine else ""


def main():
    code, secs, pid = (int(a) for a in sys.argv[1:4])
    what = name(sys.stdin.read())
    if not what or code in (130, 141, 148):
        return
    pids = parents(pid)
    if os.fork():
        return
    os.setsid()
    try:
        got = subprocess.run(["hyprctl", "-j", "clients"], capture_output=True, text=True, timeout=3).stdout
        win = window(json.loads(got), pids)
    except (OSError, ValueError, subprocess.SubprocessError):
        win = ""
    shell = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "shell.qml")
    subprocess.run(["qs", "ipc", "-p", shell, "call", "rosaIsland", "end", "", str(code), str(secs), win, what],
                   stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=5)


if __name__ == "__main__":
    main()
