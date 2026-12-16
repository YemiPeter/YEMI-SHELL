"""Shared fixture for the lock-screen tests: a throwaway HOME, a fake qylock "upstream" git repo with
two commits, patches generated from real edits to it, and a PIN file. Nothing here touches the
network or the real qylock checkout; the real scripts run against this fake tree through the
environment overrides they support.
"""
import os
import subprocess
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
SETUP = REPO / "qylock" / "setup.sh"
HEALTH = REPO / "quickshell" / "scripts" / "lock-health.sh"
WRAPPER = REPO / "hypr" / "scripts" / "lock.sh"

LOCK_SH = "#!/bin/sh\nexport XDG_SESSION_TYPE=\"${XDG_SESSION_TYPE:-$(loginctl show-session self)}\"\necho locked\n"
LOCK_QML = 'readonly property bool isWayland: Quickshell.env("XDG_SESSION_TYPE") === "wayland"\n'
THEME_QML = "Component.onCompleted: { keyboard.numLock = true }\n"


def sh(args, cwd=None, env=None, check=True):
    r = subprocess.run(args, cwd=cwd, env=env, capture_output=True, text=True, timeout=60)
    if check and r.returncode != 0:
        raise RuntimeError(f"{args} failed: {r.stdout}{r.stderr}")
    return r


class QylockEnv:
    def __init__(self):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.home = self.root / "home"
        self.bin = self.root / "bin"
        self.upstream = self.root / "upstream"
        self.patches = self.root / "patches"
        self.checkout = self.root / "checkout"
        self.link = self.home / ".local" / "share" / "quickshell-lockscreen"
        self.sddm_conf = self.root / "sddm.conf.d"
        self.sddm_themes = self.root / "sddm-themes"
        for d in (self.home, self.bin, self.patches, self.sddm_conf, self.sddm_themes):
            d.mkdir(parents=True)

        self.git_env = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null",
                        "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t",
                        "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
        self._make_upstream()
        self.pin_file = self.root / "PIN"
        self.set_pin(self.commit1)

        # stub programs the scripts look for
        self.stub("quickshell", "exit 0")
        self.notify_log = self.root / "notify.log"
        self.stub("notify-send", f'echo "$@" >> "{self.notify_log}"')

        # a healthy SDDM setup and hypridle config
        (self.sddm_conf / "10-theme.conf").write_text("[Theme]\nCurrent=night\n")
        (self.sddm_themes / "night").mkdir()
        (self.home / ".config" / "hypr").mkdir(parents=True)
        (self.home / ".config" / "hypr" / "hypridle.conf").write_text(
            "general {\n    lock_cmd = /home/x/.config/hypr/scripts/lock.sh\n}\n")

    # ── building the fake upstream ───────────────────────────────────────────
    def git(self, *args, cwd=None, check=True):
        return sh(["git", *args], cwd=cwd or self.upstream, env=self.git_env, check=check)

    def _make_upstream(self):
        u = self.upstream
        (u / "quickshell-lockscreen").mkdir(parents=True)
        (u / "themes" / "pixel-rainyroom").mkdir(parents=True)
        (u / "themes" / "other").mkdir(parents=True)
        (u / "quickshell-lockscreen" / "lock.sh").write_text(LOCK_SH)
        (u / "quickshell-lockscreen" / "lock.sh").chmod(0o755)
        (u / "quickshell-lockscreen" / "lock_shell.qml").write_text(LOCK_QML)
        (u / "themes" / "pixel-rainyroom" / "Main.qml").write_text(THEME_QML)
        (u / "themes" / "other" / "Main.qml").write_text(THEME_QML)
        (u / "README.md").write_text("upstream\n")
        self.git("init", "-q")
        self.git("add", "-A")
        self.git("commit", "-q", "-m", "baseline")
        self.commit1 = self.git("rev-parse", "HEAD").stdout.strip()

        # the owner's two patches, produced the way the real ones were: edit, `git diff`, restore
        (u / "quickshell-lockscreen" / "lock_shell.qml").write_text(
            'readonly property bool isWayland: Quickshell.env("WAYLAND_DISPLAY") !== "" || '
            'Quickshell.env("XDG_SESSION_TYPE") === "wayland"\n')
        (self.patches / "0001-session-type.patch").write_text(
            self.git("diff", "--", "quickshell-lockscreen").stdout)
        self.git("checkout", "-q", "--", ".")
        for t in ("pixel-rainyroom", "other"):
            (u / "themes" / t / "Main.qml").write_text(THEME_QML.replace("= true", "= false"))
        (self.patches / "0002-numlock-off.patch").write_text(self.git("diff", "--", "themes").stdout)
        self.git("checkout", "-q", "--", ".")

        # a later upstream commit that does not conflict with the patches
        (u / "README.md").write_text("upstream v2\n")
        self.git("commit", "-q", "-am", "readme")
        self.commit2 = self.git("rev-parse", "HEAD").stdout.strip()

    def set_pin(self, commit):
        self.pin_file.write_text(f'QYLOCK_URL="file://{self.upstream}"\nQYLOCK_COMMIT="{commit}"\n')

    def stub(self, name, body):
        p = self.bin / name
        p.write_text(f"#!/bin/sh\n{body}\n")
        p.chmod(0o755)

    # ── running the real scripts ─────────────────────────────────────────────
    def env(self, **extra):
        e = {**os.environ, "PATH": f"{self.bin}:{os.environ['PATH']}", "HOME": str(self.home),
             "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null",
             "QYLOCK_URL": f"file://{self.upstream}", "QYLOCK_COMMIT": self.pin_commit(),
             "QYLOCK_DIR": str(self.checkout), "QYLOCK_PIN_FILE": str(self.pin_file),
             "QYLOCK_PATCHES_DIR": str(self.patches), "LOCKSCREEN_LINK": str(self.link),
             "SDDM_CONF_ROOT": str(self.sddm_conf), "SDDM_DEFAULT_ROOT": str(self.root / "no-default-sddm"), "SDDM_CONF_FILE": str(self.root / "no-sddm.conf"),
             "SDDM_THEME_DIR": str(self.sddm_themes), "RICE_HOME": str(self.home / ".config")}
        e.pop("WAYLAND_DISPLAY", None)
        e.update(extra)
        return e

    def pin_commit(self):
        if not self.pin_file.exists():
            return ""
        for line in self.pin_file.read_text().splitlines():
            if line.startswith("QYLOCK_COMMIT="):
                return line.split("=", 1)[1].strip('"')

    def setup(self, *args, **env):
        return sh(["bash", str(SETUP), *args], env=self.env(**env), check=False)

    def health(self, *args, **env):
        return sh(["bash", str(HEALTH), *args], env=self.env(**env), check=False)

    def wrapper(self, **env):
        return sh(["sh", str(WRAPPER)], env=self.env(**env), check=False)

    def close(self):
        self._tmp.cleanup()
