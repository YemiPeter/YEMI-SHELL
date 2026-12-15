"""Tests for scripts/config-backup.sh, run against a throwaway RICE_HOME and
XDG_STATE_HOME so no real config is touched.

Run:  python3 -m unittest discover -s quickshell/tests -v
"""
import os
import stat
import subprocess
import tempfile
import time
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "config-backup.sh"


class ConfigBackup(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        base = Path(self.tmp.name)
        self.rice = base / "rice dir"          # a space on purpose
        self.state = base / "state"
        (self.rice / "hypr" / "modules").mkdir(parents=True)
        self.f = self.rice / "hypr" / "modules" / "binds.lua"
        self.f.write_text("v0\n")
        self.env = dict(os.environ, RICE_HOME=str(self.rice), XDG_STATE_HOME=str(self.state))
        self.bdir = self.state / "quickshell" / "config-backups" / "hypr__modules__binds.lua"

    def tearDown(self):
        self.tmp.cleanup()

    def run_sh(self, *args, check=True):
        r = subprocess.run(["bash", str(SCRIPT), *map(str, args)], env=self.env,
                           capture_output=True, text=True)
        if check:
            self.assertEqual(r.returncode, 0, r.stderr)
        return r

    def edit(self, text):
        self.f.write_text(text)
        time.sleep(0.01)                        # distinct nanosecond stamps

    def stamped(self):
        return sorted(p.name for p in self.bdir.glob("*.bak") if p.name != "original.bak")

    def test_first_backup_makes_original_and_one_copy(self):
        self.run_sh("backup", self.f)
        self.assertEqual((self.bdir / "original.bak").read_text(), "v0\n")
        self.assertEqual(len(self.stamped()), 1)

    def test_key_is_path_relative_to_rice_home(self):
        self.run_sh("backup", self.f)
        self.assertTrue(self.bdir.is_dir())

    def test_unchanged_file_adds_no_new_backup(self):
        for _ in range(3):
            self.run_sh("backup", self.f)
        self.assertEqual(len(self.stamped()), 1)

    def test_changed_file_adds_a_backup_and_original_is_never_overwritten(self):
        self.run_sh("backup", self.f)
        self.edit("v1\n"); self.run_sh("backup", self.f)
        self.edit("v2\n"); self.run_sh("backup", self.f)
        self.assertEqual(len(self.stamped()), 3)
        self.assertEqual((self.bdir / "original.bak").read_text(), "v0\n")

    def test_missing_file_is_a_quiet_no_op(self):
        r = self.run_sh("backup", self.rice / "hypr" / "nope.lua")
        self.assertEqual(r.stderr, "")

    def test_prunes_to_the_newest_20(self):
        for i in range(25):
            self.edit(f"v{i}\n"); self.run_sh("backup", self.f)
        names = self.stamped()
        self.assertEqual(len(names), 20)
        self.assertEqual((self.bdir / names[-1]).read_text(), "v24\n")   # newest kept
        self.assertEqual((self.bdir / names[0]).read_text(), "v5\n")     # oldest 5 dropped
        self.assertEqual((self.bdir / "original.bak").read_text(), "v0\n")

    def test_undo_restores_the_state_before_the_visit(self):
        self.run_sh("backup", self.f)               # screen opened at v0
        self.edit("v1\n"); self.edit("v2\n"); self.edit("v3\n")   # several edits in the visit
        r = self.run_sh("undo", self.f)
        self.assertEqual(self.f.read_text(), "v0\n")
        self.assertIn("restored", r.stdout)

    def test_undo_is_itself_undoable(self):
        self.run_sh("backup", self.f)
        self.edit("v1\n")
        self.run_sh("undo", self.f)
        self.assertEqual(self.f.read_text(), "v0\n")
        self.run_sh("undo", self.f)                 # second undo brings v1 back
        self.assertEqual(self.f.read_text(), "v1\n")

    def test_undo_with_nothing_to_restore_exits_2_and_keeps_the_file(self):
        self.run_sh("backup", self.f)               # only copy equals the current file
        r = self.run_sh("undo", self.f, check=False)
        self.assertEqual(r.returncode, 2)
        self.assertEqual(self.f.read_text(), "v0\n")

    def test_undo_without_any_backup_exits_2(self):
        self.assertEqual(self.run_sh("undo", self.f, check=False).returncode, 2)

    def test_restore_original_goes_back_to_the_first_ever_version(self):
        self.run_sh("backup", self.f)
        for v in ("v1", "v2", "v3"):
            self.edit(v + "\n"); self.run_sh("backup", self.f)
        self.run_sh("restore", self.f, "original")
        self.assertEqual(self.f.read_text(), "v0\n")
        self.run_sh("undo", self.f)                 # and that is undoable too
        self.assertEqual(self.f.read_text(), "v3\n")

    def test_restore_original_without_a_backup_exits_2(self):
        self.assertEqual(self.run_sh("restore", self.f, "original", check=False).returncode, 2)

    def test_restore_keeps_the_file_mode(self):
        self.f.chmod(0o640)
        self.run_sh("backup", self.f)
        self.edit("v1\n"); self.f.chmod(0o600)
        self.run_sh("undo", self.f)
        self.assertEqual(stat.S_IMODE(self.f.stat().st_mode), 0o640)

    def test_restore_leaves_no_temp_files_behind(self):
        self.run_sh("backup", self.f); self.edit("v1\n"); self.run_sh("undo", self.f)
        self.assertEqual(sorted(p.name for p in self.f.parent.iterdir()), ["binds.lua"])

    def test_list(self):
        self.assertIn("no backups", self.run_sh("list", self.f).stdout)
        self.run_sh("backup", self.f)
        out = self.run_sh("list", self.f).stdout
        self.assertIn("original", out)
        self.assertEqual(len(out.strip().splitlines()), 2)

    def test_file_outside_rice_home_gets_its_own_key(self):
        other = Path(self.tmp.name) / "elsewhere" / "x.conf"
        other.parent.mkdir(); other.write_text("a\n")
        self.run_sh("backup", other)
        keys = [p.name for p in (self.state / "quickshell" / "config-backups").iterdir()]
        self.assertTrue(any(k.endswith("elsewhere__x.conf") for k in keys), keys)

    def test_bad_usage_exits_1(self):
        self.assertEqual(self.run_sh(check=False).returncode, 1)
        self.assertEqual(self.run_sh("frobnicate", self.f, check=False).returncode, 1)
        self.assertEqual(self.run_sh("restore", self.f, "latest", check=False).returncode, 1)


if __name__ == "__main__":
    unittest.main()
