"""scripts/usb-sticks.py: which disks count, and what its keys run (pretend lsblk, udevadm and udisksctl: no real disk is touched)."""
import importlib.util, json, os, pathlib, shutil, subprocess, tempfile, time, unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "usb-sticks.py"
spec = importlib.util.spec_from_file_location("usb_sticks", SCRIPT)
usb = importlib.util.module_from_spec(spec)
spec.loader.exec_module(usb)


def disk(path, tran, *parts, model="DataTraveler", **more):
    return {"path": path, "tran": tran, "model": model, "size": 32000000000, "type": "disk", "children": list(parts), **more}


def part(path, **more):
    return {"path": path, "label": None, "size": 31000000000, "fstype": "vfat", "mountpoint": None, "fsused": None, "type": "part", **more}


class Sticks(unittest.TestCase):
    def read(self, *disks):
        return usb.sticks({"blockdevices": list(disks)})

    def test_only_usb(self):
        self.assertEqual(self.read(disk("/dev/nvme0n1", "nvme", part("/dev/nvme0n1p1")), disk("/dev/sda", "sata", part("/dev/sda1"))), [])
        self.assertEqual([s["dev"] for s in self.read(disk("/dev/sdb", "usb", part("/dev/sdb1")))], ["/dev/sdb1"])

    def test_the_largest_part_and_its_name(self):
        s = self.read(disk("/dev/sdb", "usb", part("/dev/sdb1", size=500, label="EFI"), part("/dev/sdb2", label="KINGSTON", fsused="12", mountpoint="/run/media/x/KINGSTON")))
        self.assertEqual(s, [{"dev": "/dev/sdb2", "disk": "/dev/sdb", "name": "KINGSTON", "size": 31000000000, "used": 12, "mount": "/run/media/x/KINGSTON"}])
        self.assertEqual(self.read(disk("/dev/sdb", "usb", part("/dev/sdb1")))[0]["name"], "DataTraveler")
        self.assertEqual(self.read(disk("/dev/sdb", "usb", part("/dev/sdb1"), model=None))[0]["name"], "USB stick")
        self.assertEqual(self.read(disk("/dev/sdb", "usb", part("/dev/sdb1")))[0]["used"], -1)

    def test_a_stick_without_parts_and_an_empty_reader(self):
        self.assertEqual(self.read({"path": "/dev/sdb", "tran": "usb", "size": 9, "fstype": "exfat", "label": "CAM"})[0]["dev"], "/dev/sdb")
        self.assertEqual(self.read(disk("/dev/sdb", "usb")), [])
        self.assertEqual(self.read(disk("/dev/sdb", "usb", part("/dev/sdb1", fstype="swap"))), [])


class Keys(unittest.TestCase):
    def setUp(self):
        self.home = pathlib.Path(tempfile.mkdtemp())
        self.addCleanup(shutil.rmtree, self.home, True)
        self.tool("lsblk", 'cat "$HOME/tree"')
        self.tool("udisksctl", 'echo "$*" >> "$HOME/calls"; [ ! -e "$HOME/busy" ]')
        self.env = {**os.environ, "HOME": str(self.home), "PATH": f"{self.home}:{os.environ['PATH']}"}
        self.plug("/run/media/x/K")

    def tool(self, name, body):
        (self.home / name).write_text("#!/bin/sh\n" + body + "\n")
        (self.home / name).chmod(0o755)

    def plug(self, mount=None):
        tree = {"blockdevices": [disk("/dev/sdb", "usb", part("/dev/sdb1", label="K", mountpoint=mount))]}
        (self.home / "tree").write_text(json.dumps(tree))

    def go(self, *args):
        code = subprocess.run(["python3", str(SCRIPT), *args], env=self.env, capture_output=True, timeout=10).returncode
        calls = self.home / "calls"
        return code, calls.read_text().splitlines() if calls.exists() else []

    def test_eject(self):
        self.assertEqual(self.go("eject", "/dev/sdb1"), (0, ["unmount -b /dev/sdb1", "power-off -b /dev/sdb"]))

    def test_a_stick_in_use_is_not_turned_off(self):
        (self.home / "busy").touch()
        self.assertEqual(self.go("eject", "/dev/sdb1"), (1, ["unmount -b /dev/sdb1"]))

    def test_never_anything_but_a_stick(self):
        self.assertEqual(self.go("eject", "/dev/nvme0n1p2"), (1, []))
        self.assertEqual(self.go("open", "/dev/nvme0n1p2"), (1, []))

    def test_open_mounts_first(self):
        self.plug()
        self.assertEqual(self.go("open", "/dev/sdb1"), (1, ["mount -b /dev/sdb1"]))      # the pretend tool mounts nothing, so there is no folder to open

    def test_watch_says_only_what_changed(self):
        self.tool("udevadm", 'echo a; sleep 1.2; echo b; sleep 1.2; echo "$HOME" > /dev/null; cp "$HOME/later" "$HOME/tree"; echo c; sleep 1')
        (self.home / "later").write_text('{"blockdevices": []}')
        out = subprocess.run(["python3", str(SCRIPT), "watch"], env=self.env, capture_output=True, text=True, timeout=15).stdout.splitlines()
        self.assertEqual([len(json.loads(line)) for line in out], [1, 0])


if __name__ == "__main__":
    unittest.main()
