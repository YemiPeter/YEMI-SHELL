"""Shared fixture for the wallpaper script tests: a throwaway HOME plus a
PATH containing only stub programs and a few real coreutils, so a test decides
exactly which of skwd-helm / systemctl / magick ... "exist"."""
import os
import shutil
import socket
import stat
import tempfile
from pathlib import Path

REAL_TOOLS = ["bash", "env", "find", "wc", "head", "tail", "cat", "id", "timeout", "jq", "printf",
              "sleep", "date", "mktemp", "mv", "rm", "mkdir", "dirname", "seq", "ls", "tee", "sort",
              "tr", "sed", "shuf", "flock", "cp", "cut", "grep", "true", "false", "basename", "readlink"]


class Fixture:
    def __init__(self):
        self.tmp = tempfile.TemporaryDirectory()
        b = Path(self.tmp.name)
        self.home = b / "home"
        self.bin = b / "bin"
        self.run = b / "run"
        self.log = b / "calls.log"
        for d in (self.home, self.bin, self.run):
            d.mkdir()
        self.wp = self.home / "Pictures" / "Wallpapers"
        self.wp.mkdir(parents=True)
        (self.wp / "a.png").write_bytes(b"x")
        self.state = self.home / ".local" / "state"
        self.state.mkdir(parents=True)
        for t in REAL_TOOLS:
            p = shutil.which(t)
            if p:
                (self.bin / t).symlink_to(p)
        self._socks = []
        # a healthy default stack
        self.stub("skwd-helm", 'echo "skwd-helm $*" >> "$CALLS"; if [ "$1" = apply ]; then exit "${HELM_EXIT:-0}"; fi; exit 0')
        self.stub("skwd-walld", "exit 0")
        self.stub("systemctl", 'echo "systemctl $*" >> "$CALLS"; case "$*" in *is-enabled*) echo enabled;; *is-active*) echo "${UNIT_STATE:-active}"; [ "${UNIT_STATE:-active}" = active ];; esac')
        self.stub("pgrep", 'if [ "${RENDERER:-1}" = 1 ]; then echo 4242; else exit 1; fi')
        self.stub("ps", "echo S")
        self.stub("magick", "exit 0")
        self.stub("ffmpeg", "exit 0")
        self.stub("notify-send", 'echo "notify-send $*" >> "$CALLS"')
        self.stub("hyprctl", 'echo "hyprctl $*" >> "$CALLS"')
        self.make_socket()
        self.skwd_cfg = self.home / ".config" / "skwd-wall-v2" / "config.json"
        self.skwd_cfg.parent.mkdir(parents=True)
        self.skwd_cfg.write_text('{"theme":{"authority":"external","policy":"off"}}')

    def stub(self, name, body):
        f = self.bin / name
        if f.exists() or f.is_symlink():
            f.unlink()
        f.write_text("#!/bin/bash\n" + body + "\n")
        f.chmod(f.stat().st_mode | stat.S_IEXEC)

    def remove(self, name):
        (self.bin / name).unlink()

    def make_socket(self):
        d = self.run / "skwd-wall-v2"
        d.mkdir(exist_ok=True)
        s = socket.socket(socket.AF_UNIX)
        s.bind(str(d / "wall.sock"))
        self._socks.append(s)

    def remove_socket(self):
        (self.run / "skwd-wall-v2" / "wall.sock").unlink()

    @property
    def env(self):
        return {"PATH": str(self.bin), "HOME": str(self.home), "XDG_RUNTIME_DIR": str(self.run),
                "XDG_STATE_HOME": str(self.state), "XDG_CONFIG_HOME": str(self.home / ".config"),
                "RICE_HOME": str(self.home / ".config"), "CALLS": str(self.log),
                "WALL_HELM_WAIT_TRIES": "3", "WALL_HELM_WAIT_STEP": "0.05"}

    def calls(self):
        return self.log.read_text() if self.log.exists() else ""

    def close(self):
        for s in self._socks:
            s.close()
        self.tmp.cleanup()
