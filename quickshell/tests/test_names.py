"""The shell carries its own name (owner, 2026-12-28): what came from Quickintosh is called YEMI SHELL, on screen and in
the code, except the credits. And what the user had saved under the old name comes along."""
import json, os, re, subprocess, sys, tempfile, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "qi/tools"))
sys.dont_write_bytecode = True
import rename

OLD = "quick" + "intosh"


class Names(unittest.TestCase):
    def test_the_old_name_is_only_left_in_the_credits(self):
        left = []
        for folder, dirs, files in os.walk(ROOT):
            dirs[:] = [d for d in dirs if d not in rename.SKIP_DIRS | {".claude"}]
            for name in files:
                path = Path(folder, name)
                if name in rename.SKIP or path.is_symlink() or path == Path(__file__).resolve():
                    continue
                if OLD in name.lower():
                    left.append(str(path))
                try:
                    text = path.read_text(encoding="utf-8")
                except UnicodeDecodeError:
                    continue
                if OLD in rename.KEEP.sub("", text).lower() and rename.rename(text) != text:
                    left.append(str(path))
        self.assertEqual(left, [], "run: python3 quickshell/qi/tools/qi-yemi.py")

    def test_the_credits_are_still_there(self):
        self.assertIn("github.com/Quickintosh/quickintosh", (ROOT / "qi/NOTICE").read_text())
        self.assertTrue((ROOT / "qi/LICENSE").is_file())
        credited = [p for p in (ROOT / "qi").rglob("*.qml") if "From Quickintosh (GPL-3.0" in p.read_text(encoding="utf-8")[:400]]
        self.assertGreater(len(credited), 300)

    def test_rules(self):
        for old, new in {
            "About Quickintosh": "About YEMI SHELL", "import Quickintosh.Render": "import YemiShell.Render",
            'Flags.barStyle === "quickintosh"': 'Flags.barStyle === "mac"', "org.quickintosh.Shell": "org.yemishell.Shell",
            'MAC = ["quickintosh"], ISLANDS = ["quickintosh", "island"]': 'MAC = ["mac"], ISLANDS = ["mac", "island"]',
            '["pill", "island", "quickintosh"]': '["pill", "island", "mac"]',
            "~/.config/quickintosh/core": "~/.config/yemi-shell/core", "QUICKINTOSH_PAGE": "YEMI_SHELL_PAGE",
            "window.quickintoshClose": "window.yemiShellClose", "QuickintoshRoot": "YemiShellRoot",
            "/quickintosh/i.test(s)": "/yemi[- ]shell/i.test(s)",
            "// From Quickintosh (GPL-3.0-or-later)": "// From Quickintosh (GPL-3.0-or-later)",
        }.items():
            self.assertEqual(rename.rename(old), new)
            self.assertEqual(rename.rename(new), new)

    def test_every_translation_keeps_its_own_line(self):
        for path in (ROOT / "qi/assets/i18n").glob("*.json"):
            clash = []
            def pairs(items):
                seen = {}
                for k, v in items:
                    if k in seen and seen[k] != v and "YEMI SHELL" in k: clash.append(k)
                    seen[k] = v
                return seen
            json.loads(path.read_text(encoding="utf-8"), object_pairs_hook=pairs)
            self.assertEqual(clash, [], path.name)

    def test_no_update_key_runs_the_original_updater(self):
        text = (ROOT / "qi/settingsapp/system_updates.py").read_text()
        self.assertNotIn("update.py", text)
        self.assertNotIn("subprocess", text)
        self.assertNotIn("arch/update.py", (ROOT / "qi/settingsapp/SettingsContent.qml").read_text())


class TestsStayOutOfTheRealHome(unittest.TestCase):
    def test_every_window_test_switches_to_a_throwaway_home_before_it_starts_anything(self):
        for path in sorted((ROOT / "tests/qml").glob("*.sh")):
            lines = path.read_text().split("\n")
            switch = [i for i, l in enumerate(lines) if l == '. "$(dirname "$0")/throwaway-home.inc"']
            starts = [i for i, l in enumerate(lines) if re.search(r"quickshell -p", l) and not l.lstrip().startswith("#")]
            self.assertEqual(len(switch), 1, path.name)
            self.assertTrue(not starts or switch[0] < starts[0], path.name)


class SavedSettings(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory(); self.addCleanup(self.tmp.cleanup)
        self.home = Path(self.tmp.name)

    def put(self, path, text):
        p = self.home / path; p.parent.mkdir(parents=True, exist_ok=True); p.write_text(text); return p

    def migrate(self):
        env = {k: v for k, v in os.environ.items() if not k.startswith("XDG_")}
        subprocess.run(["bash", str(ROOT / "scripts/migrate-names.sh")], check=True, env=dict(env, HOME=str(self.home)))

    def test_saved_things_come_along_once_and_nothing_is_overwritten(self):
        self.put(".config/quickintosh/core/notes.json", "my notes")
        self.put(".config/quickintosh/config.json", "theirs")
        ours = self.put(".config/yemi-shell/config.json", "ours")
        self.put(".local/state/quickintosh/island-shelf/tray.json", "tray")
        self.migrate()
        notes = self.home / ".config/yemi-shell/core/notes.json"
        self.assertEqual(notes.read_text(), "my notes")
        self.assertEqual(ours.read_text(), "ours")
        self.assertEqual((self.home / ".local/state/yemi-shell/island-shelf/tray.json").read_text(), "tray")
        self.assertEqual((self.home / ".config/quickintosh/core/notes.json").read_text(), "my notes")
        notes.unlink()          # deleted by the user later: it must not come back
        self.migrate()
        self.assertFalse(notes.exists())

    def test_the_desktop_style_is_kept(self):
        flags = self.put(".local/state/quickshell/flags.json", '{\n    "barStyle": "quickintosh",\n    "other": "quickintosh"\n}\n')
        self.migrate()
        self.assertEqual(json.loads(flags.read_text()), {"barStyle": "mac", "other": "quickintosh"})
        flags.write_text('{"barStyle": "yemi-shell", "x": "yemi-shell"}'); self.migrate()      # saved so by the Mac tile until 2026-12-29
        self.assertEqual(json.loads(flags.read_text()), {"barStyle": "mac", "x": "yemi-shell"})
        flags.write_text('{"barStyle": "pill"}'); self.migrate()
        self.assertEqual(flags.read_text(), '{"barStyle": "pill"}')

    def test_a_new_computer_has_nothing_to_carry_over(self):
        self.migrate()
        self.assertEqual(list(self.home.iterdir()), [])


if __name__ == "__main__":
    unittest.main()
