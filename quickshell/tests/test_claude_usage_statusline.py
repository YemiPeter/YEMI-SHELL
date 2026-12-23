"""scripts/claude-usage-statusline.sh: Claude Code's status line that saves only the usage limits for the
island dashboard's Claude ring (docs/ISLAND-DASHBOARD.md, step 5)."""
import json, os, subprocess, tempfile, unittest

SCRIPT = os.path.join(os.path.dirname(__file__), "..", "scripts", "claude-usage-statusline.sh")


def run(payload, cache):
    env = dict(os.environ, XDG_CACHE_HOME=cache)
    return subprocess.run(["bash", SCRIPT], input=payload, capture_output=True, text=True, env=env, timeout=20)


class ClaudeUsageStatusline(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.out = os.path.join(self.tmp.name, "yemi-shell", "claude-usage.json")

    def tearDown(self):
        self.tmp.cleanup()

    def test_saves_only_the_limits_and_prints_a_short_line(self):
        payload = json.dumps({
            "session_id": "secret-session", "transcript_path": "/home/x/private.jsonl",
            "model": {"display_name": "Opus"}, "cwd": "/home/x/project",
            "rate_limits": {"five_hour": {"used_percentage": 57.6, "resets_at": 1798008690},
                            "seven_day": {"used_percentage": 31.2, "resets_at": 1798259200}}})
        r = run(payload, self.tmp.name)
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(r.stdout.strip(), "5h 58% · 7d 31%")
        saved = json.load(open(self.out))
        self.assertEqual(saved["rate_limits"]["five_hour"]["used_percentage"], 57.6)
        self.assertIn("saved_at", saved)
        text = open(self.out).read()
        for private in ("secret-session", "private.jsonl", "/home/x/project", "Opus"):
            self.assertNotIn(private, text, "only the limits may be saved")
        self.assertEqual([f for f in os.listdir(os.path.dirname(self.out)) if f.startswith(".claude-usage")], [],
                         "no temporary file left behind")

    def test_without_limits_shows_the_model_and_keeps_the_old_file(self):
        os.makedirs(os.path.dirname(self.out))
        with open(self.out, "w") as f:
            f.write('{"rate_limits":{"five_hour":{"used_percentage":10}}}')
        r = run(json.dumps({"model": {"display_name": "Sonnet"}}), self.tmp.name)
        self.assertEqual(r.stdout.strip(), "Sonnet")
        self.assertIn('"used_percentage":10', open(self.out).read())

    def test_bad_input_still_prints_something(self):
        r = run("not json", self.tmp.name)
        self.assertEqual(r.returncode, 0)
        self.assertEqual(r.stdout.strip(), "Claude")
        self.assertFalse(os.path.exists(self.out))


if __name__ == "__main__":
    unittest.main()
