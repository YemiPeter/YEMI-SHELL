"""scripts/screen-record.sh: a recording with a pause in it is one video without the pause (a pretend wf-recorder that makes small real videos)."""
import os, pathlib, shutil, stat, subprocess, tempfile, time, unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "screen-record.sh"
FAKE = """#!/usr/bin/env bash
echo "$*" >> "$HOME/calls"
[ "$1" = "-f" ] || exit 9
ffmpeg -nostdin -loglevel error -y -f lavfi -i testsrc=size=64x64:rate=10:duration=1 -c:v mpeg4 "$2" </dev/null
trap 'exit 0' INT
touch "$HOME/up"
while :; do sleep 0.05; done
"""


@unittest.skipUnless(shutil.which("ffmpeg") and shutil.which("ffprobe"), "needs ffmpeg")
class ScreenRecord(unittest.TestCase):
    def setUp(self):
        self.home = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.home, True)
        binaries = self.home / "bin"
        binaries.mkdir()
        for name, text in (("wf-recorder", FAKE), ("hyprctl", "#!/bin/sh\necho '[]'\n")):
            (binaries / name).write_text(text)
            (binaries / name).chmod(0o755)
        self.env = {**os.environ, "HOME": str(self.home), "XDG_STATE_HOME": str(self.home / "state"), "PATH": f"{binaries}:{os.environ['PATH']}"}
        self.state = self.home / "state" / "nixos-rice"
        self.addCleanup(self.run_script, "stop")

    def run_script(self, *args):
        return subprocess.run(["bash", str(SCRIPT), *args], env=self.env, capture_output=True, text=True, timeout=20)

    def begin(self, *args):
        (self.home / "up").unlink(missing_ok=True)
        self.run_script(*args)
        for _ in range(100):
            if (self.home / "up").exists():
                return
            time.sleep(0.05)
        self.fail("the recorder did not start")

    def videos(self):
        return sorted(p.name for p in (self.home / "Videos").iterdir())

    def seconds(self, path):
        return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)], capture_output=True, text=True).stdout)

    def test_two_pauses_give_one_video(self):
        self.begin("start", "screen")
        for _ in range(2):
            self.run_script("pause")
            self.assertTrue(self.run_script("status").stdout.startswith("paused "))
            self.begin("resume")
            self.assertTrue(self.run_script("status").stdout.startswith("recording "))
        self.assertEqual(len(self.videos()), 3)
        self.run_script("stop")
        self.assertEqual(len(self.videos()), 1)
        file = self.home / "Videos" / self.videos()[0]
        self.assertEqual(str(file), (self.state / "wf-recorder.last").read_text().strip())
        self.assertAlmostEqual(self.seconds(file), 3, delta=0.3)
        self.assertEqual([p.name for p in self.state.iterdir()], ["wf-recorder.last"])

    def test_the_same_way_again_after_a_pause(self):
        self.begin("start", "screen", "")
        self.run_script("pause")
        self.begin("resume")
        first, second = (self.home / "calls").read_text().splitlines()
        self.assertIn(".part2.mp4", second)
        self.assertEqual(first.split(".mp4", 1)[1], second.split(".mp4", 1)[1])

    def test_without_a_pause_nothing_is_joined(self):
        self.begin("start", "screen")
        self.run_script("stop")
        self.assertEqual(len(self.videos()), 1)
        self.assertTrue(self.run_script("status").stdout.startswith("idle "))

    def test_stopped_while_paused(self):
        self.begin("start", "screen")
        self.run_script("pause")
        self.run_script("toggle", "screen")
        self.assertTrue(self.run_script("status").stdout.startswith("idle "))
        self.assertEqual(len(self.videos()), 1)

    def test_a_join_that_fails_loses_nothing(self):
        self.begin("start", "screen")
        self.run_script("pause")
        self.begin("resume")
        (self.home / "bin" / "ffmpeg").write_text("#!/bin/sh\nexit 1\n")
        (self.home / "bin" / "ffmpeg").chmod(0o755)
        self.run_script("stop")
        self.assertEqual(len(self.videos()), 2)

    def test_pause_and_resume_do_nothing_by_themselves(self):
        self.run_script("pause")
        self.run_script("resume")
        self.assertFalse((self.home / "calls").exists())
        self.assertTrue(self.run_script("status").stdout.startswith("idle"))


if __name__ == "__main__":
    unittest.main()
