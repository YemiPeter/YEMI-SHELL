"""Tests for scripts/set-wallpaper.sh with stub skwd/systemctl (see wallpaper_env.py).

Run:  python3 -m unittest discover -s quickshell/tests -v
"""
import json
import subprocess
import time
import unittest
from pathlib import Path

from wallpaper_env import Fixture

SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "set-wallpaper.sh"


class SetWallpaper(unittest.TestCase):
    def setUp(self):
        self.f = Fixture()
        scripts = self.f.home / ".config" / "quickshell" / "scripts"
        scripts.mkdir(parents=True)
        (scripts / "after-wall.sh").write_text('#!/bin/bash\necho "after-wall $*" >> "$CALLS"\n')
        self.pic = self.f.wp / "a.png"
        self.state_file = self.f.state / "quickshell-wallpaper"
        self.status_file = self.f.state / "quickshell" / "wallpaper-status.json"

    def tearDown(self):
        self.f.close()

    def run_sh(self, *args, flags=None, **extra):
        if flags is not None:
            fp = self.f.state / "quickshell" / "flags.json"
            fp.parent.mkdir(parents=True, exist_ok=True)
            fp.write_text(json.dumps(flags))
        env = dict(self.f.env, **extra)
        t0 = time.time()
        r = subprocess.run(["bash", str(SCRIPT), *args], env=env, capture_output=True, text=True, timeout=60)
        r.elapsed = time.time() - t0
        return r

    def status(self):
        return json.loads(self.status_file.read_text()) if self.status_file.exists() else None

    # ── the normal path ──────────────────────────────────────────────────────
    def test_set_paints_records_the_pick_runs_colours_and_reports_ok(self):
        r = self.run_sh("hyprland", "set", str(self.pic))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.state_file.read_text().strip(), str(self.pic))
        calls = self.f.calls()
        self.assertIn(f"skwd-helm apply {self.pic}", calls)
        self.assertIn(f"after-wall dynamic {self.pic}", calls)
        self.assertEqual(self.status()["level"], "ok")

    def test_no_hyprland_reload_after_painting(self):
        self.run_sh("hyprland", "set", str(self.pic))
        self.assertNotIn("hyprctl", self.f.calls())

    def test_restore_repaints_without_touching_state_or_colours(self):
        self.state_file.write_text("/other\n")
        r = self.run_sh("hyprland", "restore", str(self.pic))
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.state_file.read_text().strip(), "/other")
        self.assertNotIn("after-wall", self.f.calls())
        self.assertIn(f"skwd-helm apply {self.pic}", self.f.calls())

    def test_init_reuses_the_saved_pick(self):
        self.state_file.write_text(str(self.pic) + "\n")
        (self.f.wp / "b.png").write_bytes(b"y")
        self.run_sh("hyprland", "init")
        self.assertIn(f"skwd-helm apply {self.pic}", self.f.calls())

    def test_init_without_a_saved_pick_chooses_from_the_folder(self):
        self.run_sh("hyprland", "init")
        self.assertIn(f"skwd-helm apply {self.pic}", self.f.calls())

    def test_static_palette_mode_skips_the_colour_pipeline(self):
        self.run_sh("hyprland", "set", str(self.pic), flags={"paletteMode": "static"})
        self.assertNotIn("after-wall", self.f.calls())

    # ── failures, each reported through the status file ──────────────────────
    def test_skwd_not_installed_fails_at_once_with_an_install_hint(self):
        self.f.remove("skwd-helm")
        r = self.run_sh("hyprland", "set", str(self.pic))
        self.assertEqual(r.returncode, 1)
        self.assertLess(r.elapsed, 5)                      # no 90 s wait for a socket
        s = self.status()
        self.assertEqual((s["level"], s["code"]), ("fail", "skwd-missing"))
        self.assertIn("paru -S", s["hint"])
        self.assertFalse(self.state_file.exists())

    def test_empty_folder_is_a_warning_not_an_error(self):
        self.pic.unlink()
        r = self.run_sh("hyprland", "init")
        self.assertEqual(r.returncode, 0)
        s = self.status()
        self.assertEqual((s["level"], s["code"]), ("warn", "no-wallpapers"))
        self.assertNotIn("skwd-helm apply", self.f.calls())

    def test_missing_file_is_reported(self):
        r = self.run_sh("hyprland", "set", str(self.f.wp / "nope.png"))
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.status()["code"], "no-such-file")

    def test_apply_failure_is_reported_and_the_state_file_is_put_back(self):
        self.state_file.write_text("/previous.png\n")
        r = self.run_sh("hyprland", "set", str(self.pic), HELM_EXIT="1")
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.status()["code"], "apply-failed")
        self.assertEqual(self.state_file.read_text().strip(), "/previous.png")

    def test_apply_failure_with_no_previous_pick_leaves_no_state_file(self):
        self.run_sh("hyprland", "set", str(self.pic), HELM_EXIT="1")
        self.assertFalse(self.state_file.exists())

    def test_unreachable_skwd_is_reported(self):
        self.f.remove_socket()
        r = self.run_sh("hyprland", "set", str(self.pic))
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.status()["code"], "helm-unreachable")

    def test_stopped_service_is_started_first(self):
        self.f.stub("systemctl", 'echo "systemctl $*" >> "$CALLS"; case "$*" in *is-active*) echo inactive; exit 3;; esac')
        r = self.run_sh("hyprland", "set", str(self.pic))
        self.assertIn("systemctl --user start skwd-walld.service", self.f.calls())
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_service_that_cannot_start_is_reported(self):
        self.f.stub("systemctl", 'echo "systemctl $*" >> "$CALLS"; case "$*" in *is-active*) echo failed; exit 3;; *start*) exit 1;; esac')
        r = self.run_sh("hyprland", "set", str(self.pic))
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.status()["code"], "service-failed")

    def test_dead_renderer_restarts_the_service_and_keeps_a_warning(self):
        r = self.run_sh("hyprland", "set", str(self.pic), RENDERER="0")
        self.assertIn("systemctl --user restart skwd-walld.service", self.f.calls())
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.status()["code"], "renderer-dead")      # not wiped by the final ok

    def test_animated_pick_with_the_video_engine_off_is_refused(self):
        gif = self.f.wp / "c.gif"; gif.write_bytes(b"g")
        r = self.run_sh("hyprland", "set", str(gif), flags={"wallpaperVideoEngine": False})
        self.assertEqual(r.returncode, 1)
        self.assertEqual(self.status()["code"], "video-off")
        self.assertNotIn("skwd-helm apply", self.f.calls())

    def test_still_pick_is_fine_with_the_video_engine_off(self):
        r = self.run_sh("hyprland", "set", str(self.pic), flags={"wallpaperVideoEngine": False})
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_animated_pick_is_fine_with_the_video_engine_on_or_unset(self):
        gif = self.f.wp / "c.gif"; gif.write_bytes(b"g")
        self.assertEqual(self.run_sh("hyprland", "set", str(gif)).returncode, 0)
        self.assertEqual(self.run_sh("hyprland", "set", str(gif), flags={"wallpaperVideoEngine": True}).returncode, 0)

    def test_failures_no_longer_use_notify_send(self):
        self.run_sh("hyprland", "set", str(self.pic), HELM_EXIT="1")
        self.assertNotIn("notify-send", self.f.calls())

    def test_a_success_clears_an_earlier_failure(self):
        self.run_sh("hyprland", "set", str(self.pic), HELM_EXIT="1")
        self.assertEqual(self.status()["level"], "fail")
        self.run_sh("hyprland", "set", str(self.pic))
        self.assertEqual(self.status()["level"], "ok")


if __name__ == "__main__":
    unittest.main()
