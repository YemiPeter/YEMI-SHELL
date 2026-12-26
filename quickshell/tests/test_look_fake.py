"""The test stand-in for the shell's one look (tests/qml/fakes/singletons/Look.qml) has every name the real one
(singletons/Look.qml) has, so a part tested against the stand-in finds the same names live."""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def names(path):
    return set(re.findall(r'property \w+ (\w+):', path.read_text()))


class LookFake(unittest.TestCase):
    def test_same_names(self):
        self.assertEqual(names(ROOT / "singletons/Look.qml"), names(ROOT / "tests/qml/fakes/singletons/Look.qml"))


if __name__ == "__main__":
    unittest.main()
