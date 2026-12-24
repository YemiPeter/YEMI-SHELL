"""scripts/net-probe.py: reading nmcli's terse output."""
import importlib.util
import pathlib
import unittest

_p = pathlib.Path(__file__).resolve().parent.parent / "scripts" / "net-probe.py"
_spec = importlib.util.spec_from_file_location("net_probe", _p)
np = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(np)


class Parse(unittest.TestCase):
    def test_terse_split_keeps_escaped_colons(self):
        self.assertEqual(np.split_terse("4C\\:BB\\:6F:bt:disconnected"), ["4C:BB:6F", "bt", "disconnected"])
        self.assertEqual(np.split_terse("yes:2432 MHz:86:My\\:Net"), ["yes", "2432 MHz", "86", "My:Net"])

    def test_devices(self):
        text = "wlan0:wifi:connected\nlo:loopback:connected (externally)\nenp1s0:ethernet:unavailable\n"
        self.assertEqual(np.parse_devices(text), ("wlan0", ""))
        self.assertEqual(np.parse_devices("enp1s0:ethernet:connected\n"), ("", "enp1s0"))

    def test_active_network_and_band(self):
        a = np.parse_active("no:5180 MHz:40:Other\nyes:2432 MHz:86:Linux For Me\n")
        self.assertEqual(a, {"ssid": "Linux For Me", "signal": 86, "freq": 2432, "band": "2.4 GHz"})
        self.assertEqual(np.parse_active("yes:5180 MHz:60:X\n")["band"], "5 GHz")
        self.assertEqual(np.parse_active("yes:5955 MHz:60:X\n")["band"], "6 GHz")
        self.assertIsNone(np.parse_active("no:2412 MHz:50:X\n"))

    def test_metered_and_connectivity(self):
        self.assertTrue(np.parse_metered("yes (guessed)\n"))
        self.assertFalse(np.parse_metered("no (guessed)\n"))
        self.assertEqual(np.parse_connectivity("full\n"), "full")
        self.assertEqual(np.parse_connectivity("portal"), "portal")
        self.assertEqual(np.parse_connectivity("weird"), "unknown")


if __name__ == "__main__":
    unittest.main()
