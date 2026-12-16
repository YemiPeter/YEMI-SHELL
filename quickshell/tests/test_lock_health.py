"""scripts/lock-health.sh and the hypr/scripts/lock.sh wrapper, run against a tree that the real
qylock/setup.sh built from a fake upstream (see qylock_env.py). No network.
"""
import json
import subprocess
import unittest

from qylock_env import QylockEnv, sh


class LockHealth(unittest.TestCase):
    def setUp(self):
        self.e = QylockEnv()
        r = self.e.setup()
        assert r.returncode == 0, r.stdout + r.stderr

    def tearDown(self):
        self.e.close()

    def report(self):
        r = self.e.health("--json")
        return r.returncode, {c["code"]: c for c in json.loads(r.stdout)}

    def test_healthy_tree_has_nothing_but_ok(self):
        code, rep = self.report()
        self.assertEqual(code, 0)
        self.assertEqual([c for c in rep.values() if c["level"] != "ok"], [])
        self.assertIn("qylock-patches", rep)
        self.assertIn("sddm-theme", rep)

    def test_missing_lockscreen_link_is_a_failure_with_a_fix(self):
        self.e.link.unlink()
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["lockscreen-link"]["level"], "fail")
        self.assertIn("setup.sh", rep["lockscreen-link"]["hint"])

    def test_checkout_not_at_the_pinned_commit_warns(self):
        self.e.set_pin(self.e.commit2)
        code, rep = self.report()
        self.assertEqual(rep["qylock-commit"]["level"], "warn")

    def test_a_patch_that_is_not_applied_warns_and_names_it(self):
        sh(["git", "-C", str(self.e.checkout), "checkout", "-q", "--", "themes/other/Main.qml"])
        code, rep = self.report()
        self.assertEqual(rep["qylock-patches"]["level"], "warn")
        self.assertIn("0002-numlock-off.patch", rep["qylock-patches"]["message"])

    def test_local_changes_outside_the_patches_warn_and_name_the_file(self):
        (self.e.checkout / "README.md").write_text("mine\n")
        code, rep = self.report()
        self.assertEqual(rep["qylock-dirty"]["level"], "warn")
        self.assertIn("README.md", rep["qylock-dirty"]["message"])

    def test_missing_pin_file_is_a_failure(self):
        self.e.pin_file.unlink()
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["qylock-pin"]["level"], "fail")

    def test_theme_that_does_not_exist_is_a_failure(self):
        (self.e.home / ".config" / "qylock" / "theme").write_text("no-such-theme\n")
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["qylock-theme"]["level"], "fail")

    def test_missing_theme_file_only_warns(self):
        (self.e.home / ".config" / "qylock" / "theme").unlink()
        code, rep = self.report()
        self.assertEqual(code, 0)
        self.assertEqual(rep["qylock-theme"]["level"], "warn")

    def test_hypridle_not_using_our_lock_script_warns(self):
        (self.e.home / ".config" / "hypr" / "hypridle.conf").write_text("general { lock_cmd = hyprlock }\n")
        code, rep = self.report()
        self.assertEqual(rep["hypridle-lock"]["level"], "warn")

    def test_two_sddm_files_setting_the_theme_warn_and_the_last_one_wins(self):
        (self.e.sddm_conf / "20-later.conf").write_text("[Theme]\nCurrent=later-theme\n")
        code, rep = self.report()
        c = rep["sddm-theme-conflict"]
        self.assertEqual(c["level"], "warn")
        self.assertIn("10-theme.conf", c["message"])
        self.assertIn("20-later.conf", c["message"])
        self.assertIn("-> later-theme", c["message"])

    def test_sddm_theme_that_is_not_installed_is_a_failure(self):
        (self.e.sddm_conf / "10-theme.conf").write_text("[Theme]\nCurrent=missing\n")
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["sddm-theme-dir"]["level"], "fail")

    def test_text_report_marks_levels_and_never_asks_for_root(self):
        (self.e.sddm_conf / "20-later.conf").write_text("[Theme]\nCurrent=night\n")
        r = self.e.health()
        self.assertIn("WARN", r.stdout)
        self.assertNotIn("sudo ", self.e.health("--json").stderr)


class LockWrapper(unittest.TestCase):
    """hypr/scripts/lock.sh: if the lock screen is missing it must say so, never silently do nothing."""

    def setUp(self):
        self.e = QylockEnv()

    def tearDown(self):
        self.e.close()

    def test_missing_lock_screen_fails_loudly_and_notifies(self):
        r = self.e.wrapper()
        self.assertEqual(r.returncode, 1)
        self.assertIn("missing or not executable", r.stderr)
        self.assertIn("lock screen", self.e.notify_log.read_text())

    def test_present_lock_screen_is_run_with_its_arguments(self):
        target = self.e.home / ".local" / "share" / "quickshell-lockscreen"
        target.mkdir(parents=True)
        (target / "lock.sh").write_text('#!/bin/sh\necho "ran $WAYLAND_DISPLAY/$XDG_SESSION_TYPE"\n')
        (target / "lock.sh").chmod(0o755)
        r = self.e.wrapper(WAYLAND_DISPLAY="wayland-1")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(r.stdout.strip(), "ran wayland-1/wayland")


if __name__ == "__main__":
    unittest.main()
