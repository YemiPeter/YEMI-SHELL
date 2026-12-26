"""Owner, 2026-12-26: in notch mode the island's coloured rim (red when a timer is done, the progress outline, the
ringing shimmer) is flat on top like the notch, not a capsule (patches rosarimnotch, rosawinrimnotch)."""
import unittest
from pathlib import Path

O = Path(__file__).resolve().parent.parent / "qi/rosa/overlays"


class NotchRim(unittest.TestCase):
    def test_rim_has_a_flat_top(self):
        s = (O / "IslandRim.qml").read_text()
        self.assertIn("property bool flatTop: false", s)
        self.assertIn("readonly property real rT: rim.flatTop ? 0.01 : rim.r", s)
        self.assertEqual(s.count("radiusX: rim.rT; radiusY: rim.rT"), 4)       # two top corners, two paths
        self.assertEqual(s.count("topLeftRadius: rim.flatTop ? 0 : radius"), 2)  # the shimmer's two edges

    def test_the_island_uses_it_in_notch_mode(self):
        self.assertIn("flatTop: win.attachedNotch // YEMI-Shell: notch rim", (O / "IslandWindow.qml").read_text())


    def test_alarm_glow_and_ripple_follow_the_notch(self):
        w = (O / "IslandWindow.qml").read_text()
        self.assertIn("y: surface.y - (win.attachedNotch ? surface.corner : 0) // YEMI-Shell: notch glow", w)
        self.assertIn("y: win.attachedNotch ? surface.y : surface.y - ring.grow * 0.72", w)
        self.assertGreaterEqual(w.count("topLeftRadius: win.attachedNotch ? 0 : radius"), 2)
        self.assertIn("topLeftRadius: win.attachedNotch ? 0 : radius // YEMI-Shell: notch pulse", w)


if __name__ == "__main__":
    unittest.main()
