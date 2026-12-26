"""Owner, 2026-12-26: rosa's widget detail page (page 13) is gone, with the rosa widgets never converted
(stocks, sales, break reminders). Nothing may open page 13 again (patches shelfnodetail, activitynodetail,
rosanodetail in qi/tools/qi-yemi.py; Live activities has no Open on widget activities). Since 2026-12-26 page 13
holds the Display and Volume cards instead (patch rosacontrols), opened only from Extensions."""
import re
import unittest
from pathlib import Path

QI = Path(__file__).resolve().parent.parent / "qi"


class NoWidgetDetail(unittest.TestCase):
    def test_open_detail_does_nothing(self):
        s = (QI / "services/ShelfState.qml").read_text()
        self.assertIn("function openDetail(key){if(key==='aiStats')reveal(9)} // YEMI-Shell: no widget detail page", s)   # AI stats opens the AI page
        self.assertNotIn("reveal(13)", s)

    def test_page_13_is_the_display_and_volume_cards(self):
        s = (QI / "rosa/overlays/IslandDashboard.qml").read_text()
        self.assertIn("Component{id:widgetDetail; /* YEMI-Shell: Display and Volume cards */ NotchControls.NotchControls{", s)
        self.assertNotIn("panel.detailWidget) ? 620:380", s)      # the detail page's widths are gone
        self.assertNotRegex(s, r"selectPage\(13\)")

    def test_activities_do_not_open_widgets(self):
        a = (QI / "island-shelf/ActivityData.qml").read_text()
        self.assertNotIn("openDetail(kind)", a)
        self.assertIn("yemiViewRequest='stats'", a)          # system stats opens Home's Stats view
        live = (QI / "yemi/notchlive/NotchLive.qml").read_text()
        self.assertNotIn("openDetail", live)


if __name__ == "__main__":
    unittest.main()
