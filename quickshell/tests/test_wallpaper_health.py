"""Tests for scripts/wallpaper-health.sh with stub programs (see wallpaper_env.py).

Run:  python3 -m unittest discover -s quickshell/tests -v
"""
import json
import subprocess
import unittest
from pathlib import Path

from wallpaper_env import Fixture

SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "wallpaper-health.sh"


class Health(unittest.TestCase):
    def setUp(self):
        self.f = Fixture()

    def tearDown(self):
        self.f.close()

    def run_sh(self, *args, **extra):
        env = dict(self.f.env, **extra)
        r = subprocess.run(["bash", str(SCRIPT), *args], env=env, capture_output=True, text=True, timeout=30)
        return r

    def report(self, **extra):
        r = self.run_sh("--json", **extra)
        return r.returncode, {c["code"]: c for c in json.loads(r.stdout)}

    def test_healthy_stack_passes_with_no_warnings(self):
        code, rep = self.report()
        self.assertEqual(code, 0)
        self.assertEqual([c for c in rep.values() if c["level"] != "ok"], [])

    def test_skwd_not_installed_is_a_fail_with_an_install_hint(self):
        self.f.remove("skwd-helm"); self.f.remove("skwd-walld")
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["skwd-missing"]["level"], "fail")
        self.assertIn("paru -S", rep["skwd-missing"]["hint"])

    def test_stopped_service_is_a_fail_with_the_start_command(self):
        code, rep = self.report(UNIT_STATE="inactive")
        self.assertEqual(code, 1)
        self.assertIn("systemctl --user start", rep["service-inactive"]["hint"])

    def test_service_still_starting_is_only_a_warning(self):
        code, rep = self.report(UNIT_STATE="activating")
        self.assertEqual(rep["service-starting"]["level"], "warn")

    def test_missing_ipc_socket_is_a_fail(self):
        self.f.remove_socket()
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["helm-unreachable"]["level"], "fail")

    def test_dead_renderer_is_a_warning(self):
        code, rep = self.report(RENDERER="0")
        self.assertEqual(code, 0)
        self.assertEqual(rep["renderer-dead"]["level"], "warn")

    def test_empty_wallpaper_folder_is_a_warning(self):
        (self.f.wp / "a.png").unlink()
        code, rep = self.report()
        self.assertEqual(code, 0)
        self.assertEqual(rep["no-wallpapers"]["level"], "warn")

    def test_missing_wallpaper_folder_is_a_warning(self):
        (self.f.wp / "a.png").unlink(); self.f.wp.rmdir()
        self.assertEqual(self.report()[1]["no-wallpaper-dir"]["level"], "warn")

    def test_saved_wallpaper_that_no_longer_exists_is_a_warning(self):
        (self.f.state / "quickshell-wallpaper").write_text(str(self.f.wp / "gone.png") + "\n")
        self.assertEqual(self.report()[1]["stale-state"]["level"], "warn")

    def test_skwd_that_themes_the_desktop_itself_is_a_warning(self):
        self.f.skwd_cfg.write_text('{"theme":{"authority":"skwd","policy":"on"}}')
        self.assertEqual(self.report()[1]["skwd-theme"]["level"], "warn")

    def test_missing_skwd_config_is_a_warning(self):
        self.f.skwd_cfg.unlink()
        self.assertEqual(self.report()[1]["skwd-config"]["level"], "warn")

    def test_imagemagick_missing_is_a_fail(self):
        self.f.remove("magick")
        code, rep = self.report()
        self.assertEqual(code, 1)
        self.assertEqual(rep["imagemagick-missing"]["level"], "fail")

    def test_ffmpeg_missing_is_only_a_warning(self):
        self.f.remove("ffmpeg")
        code, rep = self.report()
        self.assertEqual(code, 0)
        self.assertEqual(rep["ffmpeg-missing"]["level"], "warn")

    def test_text_report_marks_levels_and_shows_the_fix(self):
        self.f.remove("magick")
        r = self.run_sh()
        self.assertIn("FAIL ImageMagick", r.stdout)
        self.assertIn("-- sudo pacman -S imagemagick", r.stdout)
        self.assertEqual(r.returncode, 1)


if __name__ == "__main__":
    unittest.main()
