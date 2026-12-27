"""Background upkeep found 2026-12-27: helpers that outlived every shell restart, the short PATH apps got, and
Solid black staying grey. (The caps-lock check has its own run: tests/qml/capslights.sh.)"""
import os, re, subprocess, tempfile, unittest
from pathlib import Path

QS = Path(__file__).resolve().parent.parent
QI = QS / "qi"


class Helpers(unittest.TestCase):
    def test_waiting_helpers_end_with_the_shell(self):
        # Both sleep until an event, so they never see their pipe close; KillMode=process spares them on a restart.
        self.assertRegex((QI / "rosa/services/VoiceCalls.qml").read_text(),
                         r'command:\["/usr/bin/setpriv","--pdeathsig","TERM","/usr/bin/python3",[^\]]*/rosa/guard\.py"\]')
        self.assertRegex((QI / "services/NetworkManager.qml").read_text(),
                         r'command: \["/usr/bin/setpriv", "--pdeathsig", "TERM", "gdbus", "monitor"')

    def test_setpriv_ends_the_helper_when_its_parent_dies(self):
        r = subprocess.run(["bash", "-c", 'bash -c \'setpriv --pdeathsig TERM sleep 30 >/dev/null 2>&1 & echo $!; sleep 0.3\'; sleep 0.3'],
                           capture_output=True, text=True, timeout=10)
        self.assertFalse(Path("/proc", r.stdout.strip()).exists())

    def path_seen(self, path):
        with tempfile.TemporaryDirectory() as t:
            fake = Path(t, "bin"); fake.mkdir()
            Path(fake, "quickshell").write_text('#!/bin/sh\nprintf %s "$PATH"\n'); Path(fake, "quickshell").chmod(0o755)
            env = {"HOME": t, "PATH": path.replace("FAKE", str(fake)).replace("HOME", t)}
            out = subprocess.run(["/usr/bin/bash", str(QS / "scripts/run-shell.sh")], env=env, capture_output=True, text=True, timeout=10)
            return out.stdout.replace(t, "~").split(":")

    def test_apps_opened_from_the_shell_keep_the_session_path(self):
        unit = (QS.parent / "systemd/user/yemi-shell.service").read_text()
        self.assertNotRegex(unit, r"(?m)^Environment=PATH=", "a fixed PATH hides ~/.cargo/bin, flatpak... from apps")
        self.assertEqual(self.path_seen("FAKE:/x/cargo:/usr/bin"), ["~/.local/bin", "~/bin", "/x/cargo", "/usr/bin"])

    def test_local_bin_is_not_added_twice(self):
        # path_seen puts its stand-in quickshell first, so the real one never runs here.
        self.assertEqual(self.path_seen("FAKE:HOME/.local/bin:/usr/bin"), ["~/bin", "~/.local/bin", "/usr/bin"])


class SolidBlack(unittest.TestCase):
    def setUp(self):
        self.s = (QI / "rosa/overlays/IslandDashboard.qml").read_text()

    def test_the_open_island_its_corners_and_edges_go_black(self):
        self.assertIn('readonly property bool solidBlack: IslandConfig.s("shelfMaterial")==="black" || ShelfState.lowBatteryMaterial', self.s)
        self.assertIn('color: panel.geometryExpanded && panel.solidBlack ? "#ff000000" : QsSingletons.Flags.islandDashboard', self.s)
        self.assertIn('fillColor:panel.fadeOn || panel.solidBlack ? "#ff000000"', self.s)
        self.assertIn('Binding { target: QsSingletons.IslandTint; property: "openBlack"; value: panel.solidBlack }', self.s)

    def test_scrolling_edges_fade_into_the_same_ground(self):
        for f in ("extensions/Extensions", "notchnotif/NotifStacks", "notchclip/ClipRow"):
            s = (QI / ("yemi/%s.qml" % f)).read_text()
            self.assertIn("IslandTint.ground", s, f)
            self.assertNotIn("#0017181b", s, f)


if __name__ == "__main__":
    unittest.main()
