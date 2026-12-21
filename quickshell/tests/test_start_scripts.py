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


if __name__ == "__main__":
    unittest.main()
