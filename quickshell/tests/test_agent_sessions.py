"""The AI page's reader of the owner's coding agents (quickshell/scripts/agent-sessions.py; owner, 2026-12-26):
sessions from Claude Code, OpenCode, Kilo and Goose in a fake home, newest first, models shortened, archived and
child sessions left out, and running agents counted from a fake /proc (children not counted twice, the Claude
desktop app not counted as Claude Code). It must never write to the agents' own files."""
import importlib.util
import json
import sqlite3
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts/agent-sessions.py"
spec = importlib.util.spec_from_file_location("agent_sessions", SCRIPT)
A = importlib.util.module_from_spec(spec)
spec.loader.exec_module(A)


def make_opencode(path, table, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path)
    db.execute(f"create table {table} (id text, parent_id text, title text, directory text, model text, cost real, "
               "tokens_input int, tokens_output int, tokens_reasoning int, time_updated int, time_archived int)")
    db.executemany(f"insert into {table} values (?,?,?,?,?,?,?,?,?,?,?)", rows)
    db.commit()
    db.close()


class AgentSessions(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.home = Path(self.tmp.name)
        share = self.home / ".local/share"
        make_opencode(share / "kilo/kilo.db", "session", [
            ("k1", None, "Fix wallpaper sync", "/x/skwd-wall", '{"id":"nvidia/nemotron-3:free"}', 0.5, 100, 50, 0, 3000, None),
            ("k2", None, "Old archived", "/x/a", "m", 0, 1, 1, 0, 9000, 1),          # archived: left out
            ("k3", "k1", "A child task", "/x/a", "m", 0, 1, 1, 0, 8000, None),       # child: left out
        ])
        make_opencode(share / "opencode/opencode.db", "session_v2", [
            ("o1", None, "Pill animations", "/x/yemi-shell", '{"id":"stepfun-ai/step-5"}', None, 10, 20, 5, 2000, None),
        ])
        g = share / "goose/sessions/sessions.db"
        g.parent.mkdir(parents=True)
        db = sqlite3.connect(g)
        db.execute("create table sessions (name text, description text, user_set_name text, working_dir text, updated_at text, "
                   "accumulated_total_tokens int, accumulated_cost real, model_config_json text, archived_at text)")
        db.execute("insert into sessions values ('n', 'Write install docs', '0', '/x/install', '1970-01-01 00:00:01', 12, 0.1, "
                   "'{\"model_name\":\"anthropic/claude-sonnet-4\"}', null)")
        db.commit()
        db.close()
        proj = self.home / ".claude/projects/-x-yemi"
        proj.mkdir(parents=True)
        lines = [{"type": "custom-title", "customTitle": "Island Storage page", "sessionId": "s"},
                 {"type": "user", "cwd": "/x/yemi-shell", "message": {}},
                 {"type": "assistant", "cwd": "/x/yemi-shell", "message": {"model": "claude-opus-5-5",
                  "usage": {"input_tokens": 10, "output_tokens": 5, "cache_creation_input_tokens": 1, "cache_read_input_tokens": 999}}}]
        (proj / "s.jsonl").write_text("\n".join(json.dumps(l) for l in lines) + "\n")
        self.proc = self.home / "proc"
        for pid, ppid, argv in ((10, 1, ["/usr/bin/node", "/home/y/.local/bin/claude"]), (11, 10, ["/home/y/.local/bin/claude"]),
                                (12, 1, ["/home/y/.kilo/bin/kilo"]), (13, 1, ["/opt/claude-desktop/claude-desktop"])):
            d = self.proc / str(pid)
            d.mkdir(parents=True)
            (d / "cmdline").write_bytes(b"\0".join(a.encode() for a in argv) + b"\0")
            (d / "stat").write_text(f"{pid} (x) S {ppid} 0 0")

    def tearDown(self):
        self.tmp.cleanup()

    def test_sessions_newest_first(self):
        out = A.collect(self.home, proc=self.proc, cache_path=self.home / "cache.json")
        titles = [s["title"] for s in out["sessions"]]
        self.assertEqual(titles[1:], ["Fix wallpaper sync", "Pill animations", "Write install docs"])
        self.assertEqual(titles[0], "Island Storage page")          # the Claude file was written just now
        kilo = out["sessions"][1]
        self.assertEqual((kilo["tool"], kilo["folder"], kilo["model"], kilo["tokens"], kilo["cost"]),
                         ("kilo", "skwd-wall", "nemotron-3", 150, 0.5))
        claude = out["sessions"][0]
        self.assertEqual((claude["folder"], claude["model"], claude["tokens"]), ("yemi-shell", "claude-opus-5-5", 16))
        goose = out["sessions"][-1]
        self.assertEqual((goose["title"], goose["model"], goose["updated"]), ("Write install docs", "claude-sonnet-4", 1000))
        self.assertNotIn("Old archived", titles)
        self.assertNotIn("A child task", titles)

    def test_running_counts(self):
        counts = A.running(self.proc)
        self.assertEqual(counts["claude"], 1)        # the child claude is the same session; the desktop app is not counted
        self.assertEqual(counts["kilo"], 1)
        self.assertEqual(counts["opencode"], 0)

    def test_claude_cache_reused(self):
        cache = self.home / "cache.json"
        A.collect(self.home, proc=self.proc, cache_path=cache)
        self.assertIn("s.jsonl", cache.read_text())
        A.claude_file = lambda p: (_ for _ in ()).throw(AssertionError("re-read an unchanged file"))
        try:
            A.collect(self.home, proc=self.proc, cache_path=cache)
        finally:
            spec.loader.exec_module(A)

    def test_read_only(self):
        db = self.home / ".local/share/kilo/kilo.db"
        before = db.stat().st_mtime_ns
        A.collect(self.home, proc=self.proc)
        self.assertEqual(db.stat().st_mtime_ns, before)

    def test_short_model(self):
        self.assertEqual(A.short_model('{"id":"nvidia/x-1:free"}'), "x-1")
        self.assertEqual(A.short_model("anthropic/claude-sonnet-4"), "claude-sonnet-4")
        self.assertEqual(A.short_model(""), "")


if __name__ == "__main__":
    unittest.main()
