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


    # Commands that change Hyprland or system settings. Each file that has one is
    # reviewed and listed here with why it is safe; a new one fails this test
    # until someone reviews it.
    SYSTEM = re.compile(r'hyprctl"?,? *"?(eval|keyword|reload|dispatch)|gsettings set|dconf write|sed -i'
                        r'|powerprofilesctl", "set|powerprofilesctl set|Hyprland\.dispatch')
    REVIEWED = {
        "services/Theme.qml": "behind applyToCompositor, which is off (test above)",
        "services/GameMode.qml": "runs only when the user switches game mode on or off",
        "services/ShellConfig.qml": "setPowerProfile() runs only when the user picks a profile (to be bridged to services/PowerProfiles)",
    }

    def test_system_commands_are_reviewed(self):
        found = {}
        for root, _, files in os.walk(QI):
            if os.sep + "tools" in root:
                continue
            for f in files:
                if not f.endswith((".qml", ".js", ".py", ".sh")):
                    continue
                path = os.path.join(root, f)
                if self.SYSTEM.search(open(path, encoding="utf-8", errors="replace").read()):
                    found[os.path.relpath(path, QI)] = True
        self.assertEqual(sorted(found), sorted(self.REVIEWED),
                         "a file with a system-changing command is not reviewed (or a reviewed one is gone)")

    def test_game_mode_commands_wait_for_the_user(self):
        text = open(os.path.join(QI, "services", "GameMode.qml"), encoding="utf-8").read()
        # its Processes have no `running: true`: they start only from enable()/disable()
        self.assertNotRegex(text, r"running:\s*true")


if __name__ == "__main__":
    unittest.main()
