"""scripts/heat-sensors.sh finds the processor's own sensor, never the first (dummy) thermal zone."""
import os, pathlib, subprocess, tempfile, unittest

SCRIPT = pathlib.Path(__file__).resolve().parents[1] / "scripts" / "heat-sensors.sh"


class HeatSensors(unittest.TestCase):
    def setUp(self):
        self.t = tempfile.TemporaryDirectory()
        self.addCleanup(self.t.cleanup)
        self.root = pathlib.Path(self.t.name)
        self.put("tz/thermal_zone0/type", "INT3400 Thermal"); self.put("tz/thermal_zone0/temp", "20000")

    def put(self, rel, text):
        f = self.root / rel
        f.parent.mkdir(parents=True, exist_ok=True)
        f.write_text(text + "\n")

    def run_it(self, *args):
        env = dict(os.environ, HWMON=str(self.root / "hw"), THERMAL=str(self.root / "tz"))
        return subprocess.run(["sh", str(SCRIPT), *args], env=env, capture_output=True, text=True).stdout.strip()

    def test_intel_package_and_the_fan_with_a_top_speed(self):
        self.put("hw/hwmon0/temp1_label", "Composite"); self.put("hw/hwmon0/temp1_input", "48000")
        self.put("hw/hwmon1/fan1_input", "3000")
        self.put("hw/hwmon2/fan1_input", "3010"); self.put("hw/hwmon2/fan1_max", "5800")
        self.put("hw/hwmon3/temp1_label", "Package id 0"); self.put("hw/hwmon3/temp1_input", "61000")
        temp, fan, top = self.run_it().split("|")
        self.assertTrue(temp.endswith("hw/hwmon3/temp1_input"))
        self.assertTrue(fan.endswith("hw/hwmon2/fan1_input"))
        self.assertEqual(top, "5800")
        self.assertEqual(self.run_it("--temp"), "61000")

    def test_amd(self):
        self.put("hw/hwmon0/temp1_label", "Tctl"); self.put("hw/hwmon0/temp1_input", "70000")
        self.assertEqual(self.run_it("--temp"), "70000")

    def test_falls_back_to_the_processor_zone(self):
        self.put("tz/thermal_zone5/type", "x86_pkg_temp"); self.put("tz/thermal_zone5/temp", "62000")
        self.assertEqual(self.run_it("--temp"), "62000")

    def test_only_a_dummy_zone_gives_nothing(self):
        self.assertEqual(self.run_it("--temp"), "")
        self.assertEqual(self.run_it(), "||")


if __name__ == "__main__":
    unittest.main()
