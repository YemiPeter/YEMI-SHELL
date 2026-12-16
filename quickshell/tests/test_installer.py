"""install.sh against a small fixture repository, a throwaway HOME and stub system programs (pacman, sudo, paru,
systemctl). Nothing real is installed, no network is used. The real manifest is checked in test_manifest.py.
"""
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent

MANIFEST = """
schema = 1

[[package]]
name = "core-installed"
tier = "core"
why = "already there"

[[package]]
name = "core-repo"
tier = "core"
why = "from the repos"

[[package]]
name = "core-aur"
tier = "core"
why = "from the AUR"

[[package]]
name = "quickshell"
alt = ["quickshell-git"]
tier = "core"
why = "satisfied by the -git build"

[[package]]
name = "rec-repo"
tier = "recommended"
why = "a feature"

[[package]]
name = "opt-repo"
tier = "optional"
why = "nice to have"

[[package]]
name = "hypr-repo"
group = "hyprland"
tier = "core"
why = "hyprland only"

[[package]]
name = "niri-repo"
group = "niri"
tier = "core"
why = "niri only"

[[module]]
name = "quickshell"
src = "quickshell"
dest = ".config/quickshell"
exclude = ["tests", "state"]
why = "the shell"

[[module]]
name = "hypr"
src = "hypr"
dest = ".config/hypr"
group = "hyprland"
why = "hyprland config"

[[module]]
name = "niri"
src = "niri"
dest = ".config/niri"
group = "niri"
why = "niri config"

[[module]]
name = "qylock"
src = "qylock"
dest = ".config/qylock"
keep = ["theme"]
why = "lock"

[[module]]
name = "shell-env"
src = "shell-env"
dest = ".config/shell-env"
why = "shells"

[[service]]
unit = "net.service"
scope = "system"
mode = "now"
why = "network"

[[service]]
unit = "audio.socket"
scope = "user"
mode = "now"
why = "audio"

[[service]]
unit = "wall.service"
scope = "user"
mode = "enable"
file = "systemd/user/wall.service"
why = "wallpapers"

[[service]]
unit = "idle.service"
scope = "user"
mode = "enable"
group = "hyprland"
why = "idle"

[[step]]
name = "lock"
cmd = "qylock/setup.sh"
network = true
why = "lock screen"

[[step]]
name = "shell-env"
cmd = "shell-env/setup.sh"
confirm = "Edit your rc files?"
why = "rc wiring"

[[step]]
name = "needs-fish"
cmd = "shell-env/setup-fish.sh"
requires = "no-such-program-xyz"
why = "fish plugins"
"""

STUB_STEP = '#!/bin/sh\necho "step {name} $@" >> "$CALLS"\n'


class Env:
    def __init__(self, extra_manifest="", installed=("core-installed", "quickshell-git", "python", "git", "rsync", "base-devel"),
                 repo_pkgs=("core-repo", "rec-repo", "opt-repo", "hypr-repo", "niri-repo", "core-installed")):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.repo = self.root / "repo"
        self.home = self.root / "home"
        self.bin = self.root / "bin"
        self.state = self.root / "state"
        self.calls = self.root / "calls.log"
        for d in (self.repo, self.home, self.bin, self.state):
            d.mkdir()
        (self.state / "installed").write_text("\n".join(installed) + "\n")
        (self.state / "repo").write_text("\n".join(repo_pkgs) + "\n")
        self.calls.write_text("")

        shutil.copy(REPO / "install.sh", self.repo / "install.sh")
        (self.repo / "deps").mkdir()
        shutil.copy(REPO / "deps" / "manifest.py", self.repo / "deps" / "manifest.py")
        (self.repo / "deps" / "manifest.toml").write_text(MANIFEST + extra_manifest)

        def w(rel, text="x\n", mode=None):
            p = self.repo / rel
            p.parent.mkdir(parents=True, exist_ok=True)
            p.write_text(text)
            if mode:
                p.chmod(mode)
        w("quickshell/shell.qml", "ShellRoot {}\n")
        w("quickshell/scripts/start-shell.sh", "#!/bin/sh\n", 0o755)
        w("quickshell/tests/test_dev.py", "dev only\n")
        w("quickshell/state/runtime.json", "{}\n")
        w("hypr/hyprland.lua", "-- repo version\n")
        w("hypr/hypridle.conf", "general {\n    lock_cmd = /home/yemi/.config/hypr/scripts/lock.sh\n}\n")
        w("hypr/modules/env.lua", 'hl.env("X", "1")\n')
        w("niri/config.kdl", "// niri\n")
        w("qylock/theme", "pixel-rainyroom\n")
        w("qylock/setup.sh", STUB_STEP.format(name="lock"))
        w("shell-env/setup.sh", STUB_STEP.format(name="shell-env"))
        w("shell-env/setup-fish.sh", STUB_STEP.format(name="fish"))
        w("systemd/user/wall.service", "[Service]\n")

        self._stubs()
        # a PATH with ordinary tools only, so a real pacman/paru/yay/systemctl on the developer's machine can never run
        self.tools = self.root / "tools"
        self.tools.mkdir()
        for t in ("bash", "sh", "env", "dirname", "basename", "date", "mkdir", "tee", "python3", "cat", "sed", "grep", "diff",
                  "rsync", "git", "install", "mv", "cp", "rm", "ln", "chmod", "touch", "wc", "sort", "ls", "mktemp", "uname",
                  "tr", "readlink", "cut", "head", "find", "awk", "id", "stat", "comm", "sleep", "true", "false"):
            p = shutil.which(t)
            if p:
                (self.tools / t).symlink_to(p)

    def _stubs(self):
        def stub(name, body):
            p = self.bin / name
            p.write_text("#!/bin/sh\n" + body)
            p.chmod(0o755)
        stub("pacman", '''echo "pacman $*" >> "$CALLS"
case "$1" in
  -T) rc=0; for p in "$@"; do [ "$p" = -T ] && continue; grep -qx "$p" "$STATE/installed" || { echo "$p"; rc=127; }; done; exit $rc ;;
  -Si) grep -qx "$2" "$STATE/repo" ;;
  -S) shift; for p in "$@"; do case "$p" in -*) ;; *) echo "$p" >> "$STATE/installed" ;; esac; done ;;
esac
''')
        stub("sudo", 'echo "sudo $*" >> "$CALLS"\n[ "$1" = -v ] && exit 0\nexec "$@"\n')
        stub("paru", '''echo "paru $*" >> "$CALLS"
case "$1" in -S) shift; for p in "$@"; do case "$p" in -*) ;; *) echo "$p" >> "$STATE/installed" ;; esac; done ;; esac
''')
        stub("systemctl", 'echo "systemctl $*" >> "$CALLS"\n')

    def env(self, path=None, **extra):
        e = {"HOME": str(self.home), "PATH": path or f"{self.bin}:{self.tools}", "CALLS": str(self.calls),
             "STATE": str(self.state), "TERM": "dumb", "LANG": "C.UTF-8"}
        e.update(extra)
        return e

    def run(self, *args, path=None, stdin=subprocess.DEVNULL, **env):
        return subprocess.run(["bash", str(self.repo / "install.sh"), *args], env=self.env(path, **env),
                              capture_output=True, text=True, timeout=120, stdin=stdin)

    def called(self, prefix):
        return [l for l in self.calls.read_text().splitlines() if l.startswith(prefix)]

    def installed(self):
        return set((self.state / "installed").read_text().split())

    def cfg(self, rel):
        return self.home / ".config" / rel

    def close(self):
        self._tmp.cleanup()


class Installer(unittest.TestCase):
    def setUp(self):
        self.e = Env()

    def tearDown(self):
        self.e.close()

    # ── safety ───────────────────────────────────────────────────────────────
    def test_dry_run_changes_nothing_and_never_installs(self):
        r = self.e.run("--dry-run", "--compositor", "both")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("dry run finished", r.stdout)
        self.assertEqual(list(self.e.home.rglob("*")), [], "a dry run must not create anything in HOME")
        self.assertEqual(self.e.called("sudo"), [])
        self.assertEqual([c for c in self.e.called("pacman") if c.startswith("pacman -S ")], [])
        self.assertEqual(self.e.called("paru"), [])
        self.assertEqual(self.e.called("systemctl"), [])
        steps = self.e.called("step")
        self.assertTrue(steps and all(l.endswith("--dry-run") for l in steps), "steps only ever run with --dry-run")

    def test_steps_get_dry_run_flag_in_a_dry_run(self):
        # the stub steps record their arguments; run them in a dry run and look
        r = self.e.run("--dry-run", "--compositor", "niri", "--no-packages")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("step lock --dry-run", self.e.calls.read_text())

    def test_not_arch_gives_a_clear_message_and_changes_nothing(self):
        bare = self.e.root / "barebin"
        bare.mkdir()
        for t in ("bash", "dirname", "date", "mkdir", "tee", "python3", "env", "cat", "sed", "grep", "uname"):
            p = shutil.which(t)
            if p:
                (bare / t).symlink_to(p)
        r = self.e.run("--dry-run", path=str(bare))
        self.assertEqual(r.returncode, 1)
        self.assertIn("Arch-based", r.stdout + r.stderr)
        self.assertIn("--print-deps", r.stdout + r.stderr)
        self.assertEqual(list(self.e.home.rglob("*")), [])

    def test_print_deps_works_without_pacman(self):
        bare = self.e.root / "barebin"
        bare.mkdir()
        for t in ("bash", "dirname", "python3", "env", "cat", "printf"):
            p = shutil.which(t)
            if p:
                (bare / t).symlink_to(p)
        r = self.e.run("--print-deps", path=str(bare))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertIn("core-repo", r.stdout)
        self.assertIn("from the AUR", r.stdout)

    def test_unknown_option_and_bad_compositor_are_errors(self):
        self.assertEqual(self.e.run("--wat").returncode, 2)
        self.assertEqual(self.e.run("--compositor", "x11").returncode, 2)

    # ── packages ─────────────────────────────────────────────────────────────
    def test_installs_only_what_is_missing_split_between_repo_and_aur(self):
        r = self.e.run("--yes", "--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        sudo = " ".join(self.e.called("sudo pacman -S"))
        self.assertIn("core-repo", sudo)
        self.assertIn("rec-repo", sudo)
        self.assertIn("niri-repo", sudo)
        self.assertNotIn("core-installed", sudo)
        self.assertNotIn("core-aur", sudo, "AUR packages must not go through pacman")
        self.assertNotIn("opt-repo", sudo, "optional packages need --with-optional")
        self.assertNotIn("hypr-repo", sudo, "the other compositor's packages are not installed")
        aur = self.e.called("paru -S")
        self.assertEqual(len(aur), 1)
        self.assertIn("core-aur", aur[0])
        self.assertIn("--noconfirm", aur[0])

    def test_an_alt_package_counts_as_installed(self):
        self.e.run("--yes", "--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        self.assertNotIn("quickshell ", " ".join(self.e.called("sudo pacman -S")) + " ")

    def test_second_run_installs_nothing(self):
        self.e.run("--yes", "--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        before = len(self.e.called("sudo pacman -S")) + len(self.e.called("paru -S"))
        r = self.e.run("--yes", "--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        self.assertIn("everything is installed", r.stdout)
        self.assertEqual(len(self.e.called("sudo pacman -S")) + len(self.e.called("paru -S")), before)

    def test_optional_and_minimal_tiers(self):
        self.e.run("--yes", "--compositor", "niri", "--with-optional", "--no-config", "--no-services", "--no-steps")
        self.assertIn("opt-repo", " ".join(self.e.called("sudo pacman -S")))
        e2 = Env()
        try:
            e2.run("--yes", "--compositor", "niri", "--minimal", "--no-config", "--no-services", "--no-steps")
            self.assertNotIn("rec-repo", " ".join(e2.called("sudo pacman -S")))
            self.assertIn("core-repo", " ".join(e2.called("sudo pacman -S")))
        finally:
            e2.close()

    def test_without_yes_and_without_a_terminal_nothing_is_installed(self):
        r = self.e.run("--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("--yes", r.stdout)
        self.assertEqual([c for c in self.e.called("sudo") if "pacman -S" in c], [])
        self.assertEqual(self.e.called("paru -S"), [])

    def test_missing_aur_helper_is_reported_not_hidden(self):
        (self.e.bin / "paru").unlink()
        (self.e.bin / "git").write_text("#!/bin/sh\necho \"git $*\" >> \"$CALLS\"\nexit 1\n")
        (self.e.bin / "git").chmod(0o755)
        r = self.e.run("--yes", "--compositor", "niri", "--no-config", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("core-aur", r.stdout + r.stderr)
        self.assertTrue(self.e.called("git clone"), "should have tried to build yay")

    # ── config folders ───────────────────────────────────────────────────────
    def test_deploys_modules_for_the_chosen_compositor_and_skips_dev_files(self):
        r = self.e.run("--yes", "--compositor", "hyprland", "--no-packages", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertTrue(self.e.cfg("quickshell/shell.qml").is_file())
        self.assertTrue(self.e.cfg("quickshell/scripts/start-shell.sh").stat().st_mode & 0o111, "exec bit kept")
        self.assertFalse(self.e.cfg("quickshell/tests").exists())
        self.assertFalse(self.e.cfg("quickshell/state").exists() and (self.e.cfg("quickshell/state") / "runtime.json").exists())
        self.assertTrue(self.e.cfg("hypr/hyprland.lua").is_file())
        self.assertFalse(self.e.cfg("niri").exists())

    def test_hypridle_conf_gets_this_users_home(self):
        self.e.run("--yes", "--compositor", "hyprland", "--no-packages", "--no-services", "--no-steps")
        text = self.e.cfg("hypr/hypridle.conf").read_text()
        self.assertNotIn("/home/yemi/", text)
        self.assertIn(f"{self.e.home}/.config/hypr/scripts/lock.sh", text)

    def test_existing_files_are_backed_up_and_extras_are_left_alone(self):
        mine = self.e.cfg("hypr")
        mine.mkdir(parents=True)
        (mine / "hyprland.lua").write_text("-- MY OWN CONFIG\n")
        (mine / "my-extra.lua").write_text("-- extra\n")
        r = self.e.run("--yes", "--compositor", "hyprland", "--no-packages", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertEqual((mine / "hyprland.lua").read_text(), "-- repo version\n")
        self.assertEqual((mine / "my-extra.lua").read_text(), "-- extra\n")
        backups = list((self.e.home / ".config" / "yemi-shell-backup").rglob("hyprland.lua"))
        self.assertEqual(len(backups), 1)
        self.assertEqual(backups[0].read_text(), "-- MY OWN CONFIG\n")

    def test_runtime_state_and_kept_choices_survive_a_redeploy(self):
        self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        (self.e.cfg("quickshell/state")).mkdir(exist_ok=True)
        (self.e.cfg("quickshell/state/mine.json")).write_text("{\"a\":1}")
        self.e.cfg("qylock/theme").write_text("my-theme\n")
        (self.e.repo / "quickshell" / "shell.qml").write_text("ShellRoot { /* v2 */ }\n")
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("v2", self.e.cfg("quickshell/shell.qml").read_text())
        self.assertEqual(self.e.cfg("quickshell/state/mine.json").read_text(), '{"a":1}')
        self.assertEqual(self.e.cfg("qylock/theme").read_text(), "my-theme\n", "keep = your choice is not overwritten")

    def test_second_run_is_up_to_date_and_makes_no_new_backup(self):
        self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        self.assertIn("quickshell: already up to date", r.stdout)
        self.assertFalse((self.e.home / ".config" / "yemi-shell-backup").exists())

    def test_a_symlinked_config_folder_is_left_alone(self):
        target = self.e.root / "my-dotfiles-niri"
        target.mkdir()
        (self.e.home / ".config").mkdir()
        self.e.cfg("niri").symlink_to(target)
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        self.assertIn("symlink", r.stdout)
        self.assertEqual(list(target.iterdir()), [])

    def test_only_and_skip_select_modules(self):
        self.e.run("--yes", "--compositor", "both", "--only", "niri,qylock", "--no-packages", "--no-services", "--no-steps")
        self.assertTrue(self.e.cfg("niri/config.kdl").exists())
        self.assertFalse(self.e.cfg("quickshell/shell.qml").exists())
        self.assertFalse(self.e.cfg("hypr").exists())
        e2 = Env()
        try:
            e2.run("--yes", "--compositor", "both", "--skip", "hypr", "--no-packages", "--no-services", "--no-steps")
            self.assertTrue(e2.cfg("quickshell/shell.qml").exists())
            self.assertFalse(e2.cfg("hypr").exists())
        finally:
            e2.close()

    def test_replacing_existing_folders_needs_a_yes(self):
        (self.e.cfg("niri")).mkdir(parents=True)
        (self.e.cfg("niri/config.kdl")).write_text("// MINE\n")
        r = self.e.run("--compositor", "niri", "--no-packages", "--no-services", "--no-steps")
        self.assertEqual(self.e.cfg("niri/config.kdl").read_text(), "// MINE\n")
        self.assertIn("--yes", r.stdout)

    def test_running_from_the_config_folder_itself_copies_nothing(self):
        # the author's layout: the clone IS ~/.config
        cfg = self.e.home / ".config"
        shutil.copytree(self.e.repo, cfg)
        r = subprocess.run(["bash", str(cfg / "install.sh"), "--yes", "--no-packages", "--no-services", "--no-steps"],
                           env=self.e.env(), capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("nothing to copy", r.stdout)
        self.assertFalse((cfg / "yemi-shell-backup").exists())

    def test_units_that_are_already_in_place_are_not_copied_onto_themselves(self):
        cfg = self.e.home / ".config"
        shutil.copytree(self.e.repo, cfg)
        (cfg / "systemd" / "user").mkdir(parents=True, exist_ok=True)
        shutil.copy(cfg / "systemd" / "user" / "wall.service", cfg / "systemd" / "user" / "wall.service.bak")
        r = subprocess.run(["bash", str(cfg / "install.sh"), "--yes", "--no-packages", "--no-steps", "--compositor", "niri"],
                           env=self.e.env(), capture_output=True, text=True, timeout=60, stdin=subprocess.DEVNULL)
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertNotIn("same file", r.stdout + r.stderr)
        self.assertIn("systemctl --user enable wall.service", self.e.calls.read_text())

    # ── RICE_HOME, services, steps ───────────────────────────────────────────
    def test_rice_home_is_set_and_a_stray_hyprlang_line_is_removed_from_lua(self):
        env_lua = self.e.cfg("hypr/modules/env.lua")
        env_lua.parent.mkdir(parents=True)
        env_lua.write_text('hl.env("X", "1")\nenv = RICE_HOME,/home/old/.config\n')
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps", "--no-config")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(env_lua.read_text(), 'hl.env("X", "1")\n')
        self.assertEqual(self.e.cfg("environment.d/rice.conf").read_text(), f"RICE_HOME={self.e.home}/.config\n")
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps", "--no-config")
        self.assertEqual(self.e.cfg("environment.d/rice.conf").read_text().count("RICE_HOME"), 1)

    def test_services_system_via_sudo_user_without_and_unit_files_installed(self):
        r = self.e.run("--yes", "--compositor", "hyprland", "--no-packages", "--no-config", "--no-steps")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("sudo systemctl enable --now net.service", self.e.called("sudo"))
        calls = self.e.called("systemctl")
        self.assertIn("systemctl --user enable --now audio.socket", calls)
        self.assertIn("systemctl --user enable wall.service", calls)
        self.assertIn("systemctl --user enable idle.service", calls, "hyprland-only service")
        self.assertIn("systemctl --user daemon-reload", calls)
        self.assertTrue(self.e.cfg("systemd/user/wall.service").is_file())

    def test_niri_does_not_enable_hyprland_services_and_no_services_flag(self):
        self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-config", "--no-steps")
        self.assertNotIn("systemctl --user enable idle.service", self.e.called("systemctl"))
        e2 = Env()
        try:
            e2.run("--yes", "--no-packages", "--no-config", "--no-steps", "--no-services")
            self.assertEqual(e2.called("systemctl"), [])
        finally:
            e2.close()

    def test_steps_run_from_the_deployed_copy_and_honour_confirm_and_requires(self):
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        calls = self.e.calls.read_text()
        self.assertIn("step lock", calls)
        self.assertIn("step shell-env", calls)
        self.assertNotIn("step fish", calls, "needs a program that is not installed")
        self.assertIn("needs-fish: skipped", r.stdout)

    def test_a_declined_step_question_skips_the_step(self):
        r = self.e.run("--compositor", "niri", "--no-packages", "--no-services")   # no --yes, no terminal
        self.assertNotIn("step shell-env", self.e.calls.read_text())

    def test_log_is_written_in_a_real_run_only(self):
        self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps", "--no-config")
        log = self.e.home / ".cache" / "yemi-shell" / "install.log"
        self.assertTrue(log.is_file())
        self.assertIn("Folders", log.read_text())

    def test_root_is_refused(self):
        if os.geteuid() != 0:
            self.skipTest("only meaningful as root")
        r = self.e.run("--dry-run")
        self.assertEqual(r.returncode, 1)

    def test_a_failing_step_is_a_warning_not_a_crash(self):
        (self.e.repo / "qylock" / "setup.sh").write_text("#!/bin/sh\nexit 3\n")
        r = self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("lock did not finish", r.stdout)


class GitDeps(unittest.TestCase):
    """The generic 'third-party project at a pinned ref' step, against a local repository."""

    def setUp(self):
        self.upstream_tmp = tempfile.TemporaryDirectory()
        up = Path(self.upstream_tmp.name)
        genv = {**os.environ, "GIT_CONFIG_GLOBAL": "/dev/null", "GIT_CONFIG_SYSTEM": "/dev/null",
                "GIT_AUTHOR_NAME": "t", "GIT_AUTHOR_EMAIL": "t@t", "GIT_COMMITTER_NAME": "t", "GIT_COMMITTER_EMAIL": "t@t"}
        g = lambda *a: subprocess.run(["git", "-C", str(up), *a], env=genv, capture_output=True, text=True, check=True)
        g("init", "-q")
        (up / "tool.sh").write_text("#!/bin/sh\necho v1\n")
        g("add", "-A"); g("commit", "-q", "-m", "one"); g("tag", "v1.0.0")
        (up / "tool.sh").write_text("#!/bin/sh\necho v2\n")
        g("commit", "-q", "-am", "two")
        self.e = Env(extra_manifest=f'''
[[git]]
name = "tool"
url = "file://{up}"
ref = "v1.0.0"
build = "touch built.marker"
link = ["tool.sh -> ~/.local/bin/tool"]
check = "test -f built.marker"
why = "a pinned third-party tool"
''')

    def tearDown(self):
        self.e.close()
        self.upstream_tmp.cleanup()

    def run_install(self):
        return self.e.run("--yes", "--compositor", "niri", "--no-packages", "--no-services", "--no-steps", "--no-config")

    def test_clones_at_the_pinned_tag_builds_and_links(self):
        r = self.run_install()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        dest = self.e.home / ".local" / "share" / "yemi-shell" / "vendor" / "tool"
        self.assertIn("v1", (dest / "tool.sh").read_text())
        self.assertTrue((dest / "built.marker").exists())
        self.assertEqual((self.e.home / ".local" / "bin" / "tool").resolve(), (dest / "tool.sh").resolve())

    def test_second_run_is_a_no_op(self):
        self.run_install()
        r = self.run_install()
        self.assertIn("tool: already at v1.0.0", r.stdout)


if __name__ == "__main__":
    unittest.main()
