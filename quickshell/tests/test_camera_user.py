"""scripts/camera-user.sh names the app holding the camera, never the shell or PipeWire (a pretend fuser and /proc)."""
import os, pathlib, subprocess, tempfile, unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "camera-user.sh"


class CameraUser(unittest.TestCase):
    def run_with(self, procs):
        with tempfile.TemporaryDirectory() as d:
            d = pathlib.Path(d)
            for pid, name in procs.items():
                (d / "proc" / pid).mkdir(parents=True)
                (d / "proc" / pid / "comm").write_text(name + "\n")
            (d / "bin").mkdir()
            (d / "bin" / "fuser").write_text("#!/bin/sh\necho ' %s'\n" % " ".join(procs))
            (d / "bin" / "fuser").chmod(0o755)
            env = dict(os.environ, PATH="%s:%s" % (d / "bin", os.environ["PATH"]), PROC=str(d / "proc"), DEV="/dev/null")
            return subprocess.run(["sh", str(SCRIPT)], env=env, capture_output=True, text=True, timeout=10).stdout.strip()

    def test_names_the_app(self):
        self.assertEqual(self.run_with({"10": "firefox"}), "firefox")

    def test_skips_the_shell_and_pipewire(self):
        self.assertEqual(self.run_with({"10": "quickshell", "11": "wireplumber", "12": "chrome"}), "chrome")
        self.assertEqual(self.run_with({"10": "quickshell", "11": "pipewire"}), "")

    def test_nobody(self):
        self.assertEqual(self.run_with({}), "")


if __name__ == "__main__":
    unittest.main()
