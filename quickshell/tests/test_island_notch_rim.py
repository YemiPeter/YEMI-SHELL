"""Owner, 2026-12-26: in notch mode the island's coloured rim (red when a timer is done, the progress outline, the
ringing shimmer) follows the notch, and has no line along the top edge (it sits against the screen): an open U whose
moving light wraps round (patches rosarimnotch, rosarimopen, rosawinrimnotch, rosawinnotopline)."""
import unittest
from pathlib import Path

O = Path(__file__).resolve().parent.parent / "qi/rosa/overlays"


class NotchRim(unittest.TestCase):
    def test_rim_has_a_flat_top(self):
        s = (O / "IslandRim.qml").read_text()
        self.assertIn("property bool flatTop: false", s)
        self.assertIn("readonly property real rT: rim.flatTop ? 0.01 : rim.r", s)
        self.assertEqual(s.count("PathPolyline { path: rim.outline }"), 2)     # the track and the moving light
        i = s.index("if (rim.flatTop) {"); u = s[i:s.index("} else {", i)]
        self.assertIn("p.push(Qt.point(x0, y0)); p.push(Qt.point(x0, y1 - r));", u)   # starts at the top, goes down: no top line
        self.assertIn("p.push(Qt.point(x1, y0));", u)
        self.assertEqual(s.count("topLeftRadius: rim.flatTop ? 0 : radius"), 2)  # the shimmer's two edges
        self.assertIn("y: rim.flatTop ? -glowShape.t - 2 : 0", s)               # its top band off the screen

    def test_the_island_uses_it_in_notch_mode(self):
        self.assertIn("flatTop: win.attachedNotch // YEMI-Shell: notch rim", (O / "IslandWindow.qml").read_text())


    def test_alarm_glow_and_ripple_follow_the_notch(self):
        w = (O / "IslandWindow.qml").read_text()
        self.assertIn("y: surface.y - (win.attachedNotch ? surface.corner : 0) // YEMI-Shell: notch glow", w)
        self.assertGreaterEqual(w.count("topLeftRadius: win.attachedNotch ? 0 : radius"), 2)
        self.assertIn("topLeftRadius: win.attachedNotch ? 0 : radius // YEMI-Shell: notch pulse", w)
        self.assertIn("anchors.topMargin: win.attachedNotch ? -4 : 0 // YEMI-Shell: no top line", w)
        self.assertIn("y: win.attachedNotch ? surface.y - 4 :", w)
        self.assertIn("Rectangle { // YEMI-Shell: no top line on the notch", w)


if __name__ == "__main__":
    unittest.main()
