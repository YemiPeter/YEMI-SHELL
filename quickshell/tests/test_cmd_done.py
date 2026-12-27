"""scripts/cmd-done.py: what the island is told about a finished terminal command."""
import importlib.util
import os
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location("cmd_done", os.path.join(HERE, "..", "scripts", "cmd-done.py"))
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)


class Name(unittest.TestCase):
    def test_names(self):
        for line, want in {
            "cargo build --release": "cargo build", "sudo pacman -Syu": "pacman", "/usr/bin/make -j8": "make",
            "sleep 12": "sleep", "python build.py": "python", "git clone https://me:pw@host/x": "git clone",
        }.items():
            self.assertEqual(m.name(line), want, line)

    def test_never_leaks_arguments(self):
        for line in ("TOKEN=hunter2 deploy --key hunter2", "curl -u me:hunter2 https://x", "git hunter2 push", "sudo -S mount /hunter2",
                     "npm --token=hunter2 publish", "echo 'hunter2"):
            self.assertNotIn("hunter2", m.name(line), line)

    def test_quiet_for_programs_you_sit_in(self):
        for line in ("nvim a.txt", "ssh box", "sudo btop", "python", "claude", "", "   ", "FOO=1"):
            self.assertEqual(m.name(line), "", line)

    def test_window_is_the_last_used_of_the_shells_parents(self):
        c = [{"pid": 5, "address": "0xa", "focusHistoryID": 3}, {"pid": 5, "address": "0xb", "focusHistoryID": 1}, {"pid": 9, "address": "0xc", "focusHistoryID": 0}]
        self.assertEqual(m.window(c, [2, 5]), "0xb")
        self.assertEqual(m.window(c, [2]), "")
        self.assertIn(os.getpid(), m.parents(os.getpid()))


if __name__ == "__main__":
    unittest.main()
