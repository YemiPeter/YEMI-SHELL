"""Owner, 2026-12-26: the resting (closed) island is the island's grey (#17181b, lit from the top), not pure black
(patch rosarestgrey in qi/tools/qi-yemi.py)."""
import unittest
from pathlib import Path

D = Path(__file__).resolve().parent.parent / "qi/rosa/overlays/IslandDashboard.qml"


class RestGrey(unittest.TestCase):
    def test_resting_island_is_grey(self):
        s = D.read_text()
        i = s.index("YEMI-Shell: resting island grey")
        line = s[i:s.index("\n", s.index("color:", i))]
        self.assertIn("(!panel.geometryExpanded || ", line)
        self.assertIn('"#ff17181b"', s[i:i + 2000])

    def test_top_light_on_the_resting_island(self):
        s = D.read_text()
        self.assertIn("opacity: QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || ", s)


if __name__ == "__main__":
    unittest.main()
