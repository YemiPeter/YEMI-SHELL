"""The Quickintosh layer (quickshell/qi) must not change the live desktop by itself.

Upstream, its Theme sends blur rules to Hyprland (`hyprctl eval`) and rewrites
GTK/icon theme settings whenever it loads. YEMI-Shell keeps all of that off with
one switch, checked here without running anything (a runtime test would reach
the owner's real Hyprland).
"""
import os
import re
import unittest

QI = os.path.join(os.path.dirname(__file__), "..", "qi")


class QiSafety(unittest.TestCase):
    def test_theme_never_touches_compositor_or_system(self):
        text = open(os.path.join(QI, "services", "Theme.qml"), encoding="utf-8").read()
        self.assertIn("readonly property bool applyToCompositor: false", text)
        self.assertNotRegex(text, r"property bool applyToCompositor:\s*true")
        # every hyprctl/system call in Theme sits behind that switch
        for fn in ("sync", "applySystem", "migrate"):
            body = re.search(r"function %s\(\)\s*\{\s*([^\n]*)" % fn, text)
            self.assertIsNotNone(body, fn)
            self.assertIn("if (!root.applyToCompositor)", body.group(1) + text[body.end():body.end() + 60], fn)

    def test_settings_live_in_the_shells_state_folder(self):
        text = open(os.path.join(QI, "services", "ShellConfig.qml"), encoding="utf-8").read()
        self.assertNotIn('"/.config/quickintosh', text)
        self.assertIn('"/island-config.json"', text)


    def test_no_upstream_process_sampler(self):
        # Upstream samples processes every 3 s with a script we do not ship;
        # YEMI-Shell's own process service takes that job (phase 2).
        text = open(os.path.join(QI, "services", "ShellConfig.qml"), encoding="utf-8").read()
        self.assertNotIn('"/tools/energy-usage/sample-processes.sh"', text)


if __name__ == "__main__":
    unittest.main()
