"""Owner, 2026-12-28: a notification grows straight out of the resting pill: no squeeze before it, no empty strip while the
card loads, and no work for faces that are not on screen (patches pillhiddenfaces, rimhidden, notifguess, notifmorph in
qi/tools/qi-yemi.py)."""
import re
import unittest
from pathlib import Path

QI = Path(__file__).resolve().parent.parent / "qi"
read = lambda p: (QI / p).read_text()


class NotifMorph(unittest.TestCase):
    def test_hidden_faces_do_not_follow_the_pill(self):
        s = read("rosa/overlays/IslandPill.qml")
        faces = re.findall(r"NotchRest\.\w+Face \{", s)
        self.assertEqual(len(re.findall(r"h: visible \|\| .+ \? pill\.height : 38 // YEMI-Shell: hidden faces", s)), len(faces))
        self.assertNotIn("h: pill.height\n", s)

    def test_hidden_liquids_and_rim_draw_nothing(self):
        for f in ("yemi/notchrest/ChargeBack.qml", "yemi/notchrest/TimerBack.qml"):
            for line in re.findall(r"PathPolyline \{ path:.*", read(f)):
                self.assertIn(".visible", line, f)
        self.assertIn("if (!rim.alive) return [];", read("rosa/overlays/IslandRim.qml"))

    def test_the_island_aims_for_the_card_before_it_has_loaded(self):
        s = read("rosa/overlays/IslandWindow.qml")
        self.assertIn("(body.want > 0 ? body.want : body.guessH) + 24", s)
        self.assertIn("(body.wantW > 0 ? body.wantW : body.guessW) + 24", s)
        self.assertIn("guessH: NotifPopJs.guess(body.popLook)", read("rosa/overlays/IslandBody.qml"))

    def test_no_squeeze_or_bump_before_a_notification(self):
        s = read("rosa/overlays/IslandWindow.qml")
        # the wind-up (a squeeze before opening) is off for everything since the island stands still
        self.assertIn('if (false /* YEMI-Shell: still */ && win.hub.kind !== "osd"', s)
        self.assertNotIn('IslandConfig.s("anticipate")', s)
        self.assertIn('if (win.hub.kind !== "notif") win.bump();', s)


if __name__ == "__main__":
    unittest.main()
