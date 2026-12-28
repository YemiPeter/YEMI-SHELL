"""Mission Control as the owner picked it (2026-12-28): the strip of workspaces is always open, and each small picture is drawn from
that workspace's own windows, not by a helper program that is not in the repo.
    python3 -m unittest discover -s quickshell/tests -v"""
import pathlib, re, unittest

QS = pathlib.Path(__file__).resolve().parents[1]
DIR = QS / "qi" / "workspaceoverview"


class MissionControl(unittest.TestCase):
    def test_strip_is_always_open(self):
        page = (DIR / "WorkspaceOverview.qml").read_text(encoding="utf-8")
        self.assertRegex(page, r"readonly property bool spread: true\b")
        self.assertNotIn("nearTop", page)

    def test_small_pictures_come_from_the_windows(self):
        tile = (DIR / "DesktopTile.qml").read_text(encoding="utf-8")
        model = re.search(r"Repeater \{\s*model: ([^\n]+)\s*WindowPreview \{", tile)
        self.assertIsNotNone(model)
        self.assertIn("root.desktop.windows", model[1])
        self.assertNotIn("hasFull", model[1])  # not only while a window is full screen

    def test_every_helper_it_starts_is_there(self):
        for f in DIR.glob("*.qml"):
            for rel in re.findall(r'shellPath\("([^"]+)"\)', f.read_text(encoding="utf-8")):
                self.assertTrue((QS / rel).exists(), f.name + " starts " + rel)


if __name__ == "__main__":
    unittest.main()
