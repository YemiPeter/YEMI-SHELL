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

    def test_text_grab_starts_at_once(self):
        # the owner waited for the area selector; the picture is taken after the drag, so nothing to wait for
        m = re.search(r'function grabText\(\) \{(.*)', QT.read_text())
        self.assertIsNotNone(m)
        self.assertIn("grabber.running = true", m.group(1))
        self.assertNotIn("delay.restart()", m.group(1))


if __name__ == "__main__":
    unittest.main()
