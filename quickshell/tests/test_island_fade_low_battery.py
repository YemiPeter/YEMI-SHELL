"""Owner, 2026-12-26: the open island keeps its Fade material (black at the top, fading into the colour) on a low
battery. Rosa drops it at 15 % and below while unplugged; that rule is off unless switched on in Settings
(patch rosafadelowbattery in qi/tools/qi-yemi.py)."""
import re
import unittest
from pathlib import Path

QI = Path(__file__).resolve().parent.parent / "qi"


class FadeLowBattery(unittest.TestCase):
    def test_low_battery_rule_is_off_by_default(self):
        s = (QI / "rosa/services/IslandConfig.qml").read_text()
        m = re.search(r'shelfLowBatteryBlack:\s*\{"type": "bool", "def": (\w+)\}', s)
        self.assertIsNotNone(m)
        self.assertEqual(m.group(1), "false")

    def test_the_rule_still_follows_its_switch(self):
        s = (QI / "services/ShelfState.qml").read_text()
        self.assertIn("lowBatteryMaterial:IslandConfig.s('shelfLowBatteryBlack') && ", s)


if __name__ == "__main__":
    unittest.main()
