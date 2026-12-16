"""qylock/setup.sh against a fake upstream git repo (see qylock_env.py). No network, nothing outside a
temp dir is touched.

Run:  python3 -m unittest discover -s quickshell/tests -v
"""
import hashlib
import re
import shutil
import subprocess
import unittest
from pathlib import Path

from qylock_env import REPO, QylockEnv, sh


def tree_hash(root):
    h = hashlib.sha256()
    for p in sorted(Path(root).rglob("*")):
        if ".git" in p.parts or not p.is_file():
            continue
        h.update(str(p.relative_to(root)).encode())
        h.update(p.read_bytes())
    return h.hexdigest()


class QylockSetup(unittest.TestCase):
    def setUp(self):
        self.e = QylockEnv()

    def tearDown(self):
        self.e.close()

    def read(self, rel):
        return (self.e.checkout / rel).read_text()

    def test_fresh_install_pins_patches_and_links(self):
        r = self.e.setup()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        head = sh(["git", "-C", str(self.e.checkout), "rev-parse", "HEAD"]).stdout.strip()
        self.assertEqual(head, self.e.commit1)
        self.assertIn("WAYLAND_DISPLAY", self.read("quickshell-lockscreen/lock_shell.qml"))
        self.assertIn("numLock = false", self.read("themes/pixel-rainyroom/Main.qml"))
        self.assertIn("numLock = false", self.read("themes/other/Main.qml"))
        self.assertTrue(self.e.link.is_symlink())
        self.assertEqual(self.e.link.resolve(), (self.e.checkout / "quickshell-lockscreen").resolve())
        self.assertEqual((self.e.home / ".config" / "qylock" / "theme").read_text().strip(), "pixel-rainyroom")

    def test_second_run_is_a_no_op_and_still_succeeds(self):
        self.assertEqual(self.e.setup().returncode, 0)
        before = tree_hash(self.e.checkout)
        r = self.e.setup()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertIn("already applied", r.stdout)
        self.assertEqual(before, tree_hash(self.e.checkout))

    def test_symlink_does_not_make_the_checkout_dirty(self):
        self.e.setup()
        status = sh(["git", "-C", str(self.e.checkout), "status", "--porcelain"]).stdout
        self.assertNotIn("themes_link", status)

    def test_existing_theme_choice_is_kept(self):
        t = self.e.home / ".config" / "qylock" / "theme"
        t.parent.mkdir(parents=True)
        t.write_text("my-theme\n")
        self.e.setup()
        self.assertEqual(t.read_text().strip(), "my-theme")

    def test_dry_run_changes_nothing(self):
        r = self.e.setup("--dry-run")
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        self.assertFalse(self.e.checkout.exists())
        self.assertFalse(self.e.link.exists() or self.e.link.is_symlink())
        self.assertFalse((self.e.home / ".config" / "qylock").exists())

    def test_check_mode_reports_the_state_without_changing_it(self):
        self.assertEqual(self.e.setup("--check").returncode, 1)
        self.assertFalse(self.e.checkout.exists())
        self.e.setup()
        self.assertEqual(self.e.setup("--check").returncode, 0)
        sh(["git", "-C", str(self.e.checkout), "checkout", "-q", "--", "themes/other/Main.qml"])
        r = self.e.setup("--check")
        self.assertEqual(r.returncode, 1)
        self.assertIn("numLock = true", self.read("themes/other/Main.qml"), "--check must not repair anything")

    def test_refuses_a_checkout_with_changes_outside_the_patches(self):
        self.e.setup()
        (self.e.checkout / "README.md").write_text("my own edit\n")
        r = self.e.setup()
        self.assertEqual(r.returncode, 1)
        self.assertIn("README.md", r.stderr)
        self.assertEqual(self.read("README.md"), "my own edit\n")

    def test_a_patch_that_does_not_apply_is_reported(self):
        bad = self.e.patches / "0001-session-type.patch"
        bad.write_text(bad.read_text().replace('"wayland"', '"something-else"', 1))
        r = self.e.setup()
        self.assertEqual(r.returncode, 1, r.stdout + r.stderr)
        self.assertIn("0001-session-type.patch does not apply", r.stderr)

    def test_moving_the_pin_updates_the_checkout_and_keeps_the_patches(self):
        self.e.setup()
        self.e.set_pin(self.e.commit2)
        r = self.e.setup()
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        head = sh(["git", "-C", str(self.e.checkout), "rev-parse", "HEAD"]).stdout.strip()
        self.assertEqual(head, self.e.commit2)
        self.assertEqual(self.read("README.md"), "upstream v2\n")
        self.assertIn("numLock = false", self.read("themes/other/Main.qml"))
        self.assertEqual(self.e.setup("--check").returncode, 0)

    def test_old_copied_lockscreen_directory_is_replaced_by_the_link(self):
        self.e.link.parent.mkdir(parents=True)
        self.e.link.mkdir()
        (self.e.link / "old.txt").write_text("old copy")
        self.assertEqual(self.e.setup().returncode, 0)
        self.assertTrue(self.e.link.is_symlink())

    def test_a_non_git_directory_in_the_way_is_never_overwritten(self):
        self.e.checkout.mkdir()
        (self.e.checkout / "precious.txt").write_text("keep")
        r = self.e.setup()
        self.assertEqual(r.returncode, 1)
        self.assertEqual((self.e.checkout / "precious.txt").read_text(), "keep")


class RepoFiles(unittest.TestCase):
    """The tracked pin, patches and installer, as shipped."""

    PIN = REPO / "qylock" / "PIN"

    def test_pin_is_a_full_commit_sha(self):
        text = self.PIN.read_text()
        self.assertRegex(text, r'(?m)^QYLOCK_COMMIT="[0-9a-f]{40}"$')
        self.assertRegex(text, r'(?m)^QYLOCK_URL="https://github.com/Darkkal44/qylock"$')

    def test_shipped_patches_apply_to_the_pinned_upstream_commit(self):
        live = Path.home() / "YEMI-SHELL" / "qylock"
        sha = re.search(r'QYLOCK_COMMIT="([0-9a-f]{40})"', self.PIN.read_text()).group(1)
        if not (live / ".git").exists() or subprocess.run(
                ["git", "-C", str(live), "cat-file", "-e", sha + "^{commit}"]).returncode != 0:
            self.skipTest("no local qylock checkout with the pinned commit to test the patches against")
        import tempfile
        patches = sorted((REPO / "qylock" / "patches").glob("*.patch"))
        self.assertGreaterEqual(len(patches), 2)
        # Rebuild just the files the patches touch, as they are at the pinned commit (the whole
        # checkout is ~2 GB), then ask git whether each patch applies to them.
        with tempfile.TemporaryDirectory() as d:
            sh(["git", "init", "-q", d])
            for p in patches:
                numstat = sh(["git", "-C", d, "apply", "--numstat", str(p)]).stdout
                for line in numstat.splitlines():
                    rel = line.split("\t")[2]
                    dest = Path(d) / rel
                    dest.parent.mkdir(parents=True, exist_ok=True)
                    dest.write_bytes(subprocess.run(["git", "-C", str(live), "show", f"{sha}:{rel}"],
                                                    capture_output=True, check=True).stdout)
            for p in patches:
                r = subprocess.run(["git", "-C", d, "apply", "--check", str(p)], capture_output=True, text=True)
                self.assertEqual(r.returncode, 0, f"{p.name}: {r.stderr}")

    def test_install_sh_defines_install_qylock_before_calling_it(self):
        lines = (REPO / "install.sh").read_text().splitlines()
        defined = next(i for i, l in enumerate(lines) if l.startswith("install_qylock()"))
        called = next(i for i, l in enumerate(lines) if l.strip() == "install_qylock")
        self.assertLess(defined, called)

    def test_install_sh_calls_a_setup_script_that_exists(self):
        text = (REPO / "install.sh").read_text()
        m = re.search(r'"\$SCRIPT_DIR/([^"]*setup\.sh)"', text)
        self.assertIsNotNone(m, "install.sh no longer calls qylock/setup.sh")
        self.assertTrue((REPO / m.group(1)).is_file(), m.group(1))

    def test_scripts_have_valid_syntax(self):
        for f in (REPO / "qylock" / "setup.sh", REPO / "quickshell" / "scripts" / "lock-health.sh",
                  REPO / "hypr" / "scripts" / "lock.sh", REPO / "install.sh"):
            r = subprocess.run(["bash", "-n", str(f)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"{f}: {r.stderr}")


if __name__ == "__main__":
    unittest.main()
