"""Owner, 2026-12-26: the resting (closed) island is the island's grey (#17181b, lit from the top), not pure black
(patch rosarestgrey in qi/tools/qi-yemi.py)."""
import unittest
from pathlib import Path

D = Path(__file__).resolve().parent.parent / "qi/rosa/overlays/IslandDashboard.qml"
W = Path(__file__).resolve().parent.parent / "qi/rosa/overlays/IslandWindow.qml"


class RestGrey(unittest.TestCase):
    def test_resting_island_is_grey(self):
        s = D.read_text()
        i = s.index("YEMI-Shell: resting island grey")
        line = s[i:s.index("\n", s.index("color:", i))]
        self.assertIn("(!panel.geometryExpanded || ", line)
        self.assertIn("QsSingletons.IslandTint.island /* YEMI-Shell: island material */", s[i:i + 2000])

    def test_top_light_on_the_resting_island(self):
        s = D.read_text()
        # (off only while the open island is Solid black)
        self.assertIn("opacity: !(panel.geometryExpanded && panel.solidBlack) && QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || ", s)


    def test_island_window_at_rest_is_grey(self):
        s = W.read_text()
        self.assertIn(": QsSingletons.IslandTint.pop // YEMI-Shell: island material", s)   # (or the album colour while a song plays, look "glow")
        self.assertNotIn('IslandConfig.s("black")) ? Qt.rgba(0, 0, 0, 1) : Colors.bg', s)


if __name__ == "__main__":
    unittest.main()
