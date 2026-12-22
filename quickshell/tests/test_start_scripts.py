"""The start and reload scripts find the running shell by its exact command line.

A loose `pgrep -f "quickshell -p <config>"` also matched any command that merely contained that
text (a shell running a restart command), so start-shell.sh decided "already running" and did
nothing; it happened twice (docs/NOT-DONE.md).
"""
import os
import re
import unittest

SCRIPTS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts")


class StartScripts(unittest.TestCase):
    def test_process_checks_match_the_whole_command_line(self):
        for name in ("start-shell.sh", "reload-shell.sh"):
            text = open(os.path.join(SCRIPTS, name), encoding="utf-8").read()
            checks = re.findall(r"p(?:grep|kill) -\w*f\w* \"[^\"]*quickshell -p[^\"]*\"", text)
            self.assertTrue(checks, name)
            for c in checks:
                self.assertRegex(c, r"p(?:grep|kill) -x", name + ": " + c)

    def test_service_restarts_the_shell_after_a_crash_and_spares_apps(self):
        # 2026-12-21: three segfaults left the session with no bar until restarted by hand.
        unit = open(os.path.join(SCRIPTS, "..", "..", "systemd", "user", "yemi-shell.service"), encoding="utf-8").read()
        self.assertRegex(unit, r"(?m)^Restart=on-failure$")
        self.assertRegex(unit, r"(?m)^KillMode=process$", "a restart must not kill apps opened from the shell")
        self.assertRegex(unit, r"(?m)^ExecStart=%h/\.config/quickshell/scripts/run-shell\.sh$")
        self.assertRegex(unit, r"(?m)^StartLimitBurst=\d+$")

    def test_the_service_runs_the_command_line_the_scripts_look_for(self):
        run = open(os.path.join(SCRIPTS, "run-shell.sh"), encoding="utf-8").read()
        self.assertIn('exec quickshell -p "$RICE_HOME/quickshell/shell.qml"', run)
        start = open(os.path.join(SCRIPTS, "start-shell.sh"), encoding="utf-8").read()
        pattern = re.search(r'pgrep -xf "([^"]*)"', start).group(1).replace("$CONFIG", "/home/u/.config/quickshell/shell.qml")
        self.assertRegex("quickshell -p /home/u/.config/quickshell/shell.qml", "^(?:" + pattern + ")$")

    def test_start_shell_starts_the_service_when_it_is_installed(self):
        start = open(os.path.join(SCRIPTS, "start-shell.sh"), encoding="utf-8").read()
        self.assertRegex(start, r"if systemctl --user cat yemi-shell\.service[^\n]*; then\n(?:.*\n){0,2}\s*systemctl --user start yemi-shell\.service")
        self.assertIn('setsid --fork quickshell -p "$CONFIG"', start, "without the service it still launches the shell")


if __name__ == "__main__":
    unittest.main()
