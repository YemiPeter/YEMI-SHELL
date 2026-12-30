"""scripts/stop-share.py: which PipeWire pictures are a shared screen (a pretend pw-dump: nothing real is closed)."""
import importlib.util, json, os, stat, subprocess, sys, tempfile, unittest

SCRIPT = os.path.join(os.path.dirname(__file__), "../scripts/stop-share.py")
spec = importlib.util.spec_from_file_location("stop_share", SCRIPT)
ss = importlib.util.module_from_spec(spec)
spec.loader.exec_module(ss)


def node(i, **props):
    return {"id": i, "info": {"props": {k.replace("_", "."): v for k, v in props.items()}}}


def link(i, a, b):
    return {"id": i, "info": {"props": {"link.output.node": a, "link.input.node": b}}}


DUMP = [node(40, media_class="Stream/Output/Video", node_name="xdg-desktop-portal-hyprland"), node(41, media_class="Stream/Input/Video", node_name="chromium"),
        node(42, media_class="Video/Source", node_name="v4l2_input.pci", media_role="Camera"), node(43, media_class="Stream/Input/Video", node_name="firefox"),
        node(44, media_class="Stream/Output/Audio", node_name="music"), node(45, media_class="Audio/Sink", node_name="speakers"),
        node(46, media_class="Stream/Output/Video", node_name="nobody-looks"), {"id": 47}, {"type": "x"},
        link(50, 40, 41), link(51, 42, 43), link(52, 44, 45), link(53, 40, 43)]


class StopShare(unittest.TestCase):
    def test_only_the_screen(self):
        self.assertEqual(ss.shares(DUMP), [40])
        self.assertEqual(ss.shares([]), [])

    def run_it(self, dump, *args):
        with tempfile.TemporaryDirectory() as d:
            for name, body in (("pw-dump", "cat '%s/dump'" % d), ("pw-cli", "echo \"$@\" >> '%s/did'" % d)):
                p = os.path.join(d, name)
                with open(p, "w") as f:
                    f.write("#!/bin/sh\n%s\n" % body)
                os.chmod(p, os.stat(p).st_mode | stat.S_IXUSR)
            with open(os.path.join(d, "dump"), "w") as f:
                f.write(dump)
            r = subprocess.run([sys.executable, SCRIPT, *args], capture_output=True, text=True, env=dict(os.environ, PATH=d + ":" + os.environ["PATH"]))
            did = os.path.join(d, "did")
            said = ""
            if os.path.exists(did):
                with open(did) as f:
                    said = f.read().strip()
            return r.returncode, r.stdout.strip(), said

    def test_closes_it(self):
        self.assertEqual(self.run_it(json.dumps(DUMP)), (0, "", "destroy 40"))

    def test_list_closes_nothing(self):
        self.assertEqual(self.run_it(json.dumps(DUMP), "--list"), (0, "40", ""))

    def test_nothing_shared_or_no_pipewire(self):
        self.assertEqual(self.run_it("[]"), (1, "", ""))
        self.assertEqual(self.run_it("not json"), (1, "", ""))


if __name__ == "__main__":
    unittest.main()
