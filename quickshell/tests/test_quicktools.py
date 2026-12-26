"""The island's capture tools (quickshell/services/QuickTools.qml; owner, 2026-12-26). hyprpicker's --quiet / -q
also stops it printing the picked colour on stdout (its Debug::log skips level NONE when quiet), so the colour was
copied but never reached the Colour picker card: the picker must not be run quiet."""
import re
import unittest
from pathlib import Path

QT = Path(__file__).resolve().parent.parent / "services/QuickTools.qml"


class QuickTools(unittest.TestCase):
    def picker_command(self):
        m = re.search(r'id: picker\s+command: (\[[^\]]*\])', QT.read_text())
        self.assertIsNotNone(m, "no picker command")
        return m.group(1)

    def test_picker_prints_the_colour(self):
        cmd = self.picker_command()
        self.assertIn('"hyprpicker"', cmd)
        self.assertIn('"--format=hex"', cmd)
        self.assertNotIn('"--quiet"', cmd)
        self.assertNotIn('"-q"', cmd)

    def test_no_text_grab(self):
        # taken out (owner, 2026-12-26)
        self.assertNotIn("grabText", QT.read_text())
        self.assertNotIn("tesseract", QT.read_text())


if __name__ == "__main__":
    unittest.main()
