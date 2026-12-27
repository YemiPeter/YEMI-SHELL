"""Owner, 2026-12-26: with the Fade material the notch's two top corners (the wings that spread into the screen edge)
are black like the island's top edge, not the island's plain colour (patch rosafadewings in qi/tools/qi-yemi.py)."""
import unittest
from pathlib import Path

D = Path(__file__).resolve().parent.parent / "qi/rosa/overlays/IslandDashboard.qml"


class FadeWings(unittest.TestCase):
    def setUp(self):
        self.s = D.read_text()

    def test_wings_are_black_while_the_fade_shows(self):
        i = self.s.index("Shape{id:notchWings")
        self.assertIn('fillColor:panel.fadeOn || panel.solidBlack ? "#ff000000" : Qt.tint(body.color', self.s[i:i + 500])

    def test_wings_and_fade_share_one_rule(self):
        self.assertEqual(self.s.count('IslandConfig.s("shelfMaterial")==="dynamic" && RenderingState.glassEnabled'), 1)
        self.assertIn("anchors.margins:-body.border.width;visible:panel.fadeOn;gradient:", self.s)


if __name__ == "__main__":
    unittest.main()
