"""scripts/progress-watch.py: downloads, copies and updates, against a pretend folder, /proc and pacman log (it only reads)."""
import importlib.util, os, pathlib, subprocess, sys, tempfile, time, unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "progress-watch.py"
spec = importlib.util.spec_from_file_location("progress_watch", SCRIPT)
W = importlib.util.module_from_spec(spec)
spec.loader.exec_module(W)
MB = 1024 * 1024


class Progress(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory()
        self.d = pathlib.Path(self.t.name)
        self.addCleanup(self.t.cleanup)

    def test_downloads(self):
        for n in ("film.AbCd1234.mp4.part", "Unconfirmed 42.crdownload", "done.zip"):
            (self.d / n).write_bytes(b"x" * 10)
        old = self.d / "left.zip.part"
        old.write_bytes(b"x"); os.utime(old, (time.time() - 99,) * 2)
        got = W.downloads(str(self.d))
        self.assertEqual(sorted(j["name"] for j in got), ["", "film.mp4"])
        self.assertTrue(all(j["part"] == -1 and j["bytes"] == 10 for j in got))

    def proc(self, pid, comm, files):
        base = self.d / "proc" / str(pid)
        (base / "fd").mkdir(parents=True); (base / "fdinfo").mkdir()
        (base / "comm").write_text(comm + "\n")
        for i, (path, pos, flags) in enumerate(files):
            os.symlink(path, base / "fd" / str(i))
            (base / "fdinfo" / str(i)).write_text("pos:\t%d\nflags:\t%s\n" % (pos, flags))

    def test_copies(self):
        big = self.d / "disk.iso"
        with open(big, "wb") as f:
            f.truncate(100 * MB)
        out = self.d / "disk.iso.part"; out.write_bytes(b"x")
        other = self.d / "cache.db"; other.write_bytes(b"x")
        self.proc(10, "cp", [(big, 64 * MB, "0100000"), (out, 64 * MB, "0100001")])
        self.proc(11, "kioworker", [(big, 25 * MB, "0100000"), (out, 1, "0100001")])
        self.proc(12, "nautilus", [(big, 90 * MB, "0100000"), (other, 1, "0100002")])      # a thumbnail
        self.proc(13, "vlc", [(big, 50 * MB, "0100000"), (out, 1, "0100001")])
        self.assertEqual([j["part"] for j in W.copies(str(self.d / "proc"))], [0.64, 0.25])

    def test_a_real_copy(self):
        big = self.d / "real.bin"
        with open(big, "wb") as f:
            f.truncate(30 * MB)
        code = "import sys,time\na=open(sys.argv[1],'rb',0);b=open(sys.argv[2],'wb',0)\nb.write(a.read(15*1024*1024))\nopen('/proc/self/comm','w').write('cp')\nprint('ready',flush=True)\ntime.sleep(20)"
        p = subprocess.Popen([sys.executable, "-c", code, str(big), str(self.d / "copy.bin")], stdout=subprocess.PIPE)
        try:
            p.stdout.readline()
            self.assertIn(("real.bin", 0.5), [(j["name"], j["part"]) for j in W.copies("/proc")])
        finally:
            p.kill(); p.wait(); p.stdout.close()

    def test_updates(self):
        W.LOCK, W.LOG, W.CACHE = str(self.d / "db.lck"), str(self.d / "log"), str(self.d / "pkg")
        (self.d / "pkg").mkdir()
        done = "[t] [ALPM] transaction started\n[t] [ALPM] upgraded old (1 -> 2)\n[t] [ALPM] transaction completed\n"
        (self.d / "log").write_text(done)
        self.assertEqual(W.updates(), [], "no lock")
        (self.d / "db.lck").write_text(""); os.utime(self.d / "db.lck", (time.time() - 5,) * 2)
        self.assertEqual(W.updates(), [], "waiting for a yes")
        for n in ("a.pkg.tar.zst", "a.pkg.tar.zst.sig", "b.pkg.tar.zst.part"):
            (self.d / "pkg" / n).write_text("")
        self.assertEqual([(j["name"], j["count"]) for j in W.updates()], [("Fetching updates", 1)])
        (self.d / "log").write_text(done + "[t] [ALPM] transaction started\n[t] [ALPM] upgraded a (1 -> 2)\n[t] [ALPM] installed b (1)\n")
        self.assertEqual([(j["name"], j["count"]) for j in W.updates()], [("Installing updates", 2)])


if __name__ == "__main__":
    unittest.main()
