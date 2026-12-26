#!/usr/bin/env python3
"""YEMI-Shell: the island's AI page reads the owner's coding agents (owner, 2026-12-26): which are installed and
running, and their latest sessions (title, folder, model, last active, tokens, cost). Read only: databases are
opened with mode=ro, files only read; nothing is written except a small cache of Claude Code token counts in
~/.cache/yemi-shell/agent-sessions-cache.json (so big session files are not re-read every few seconds).

Prints one JSON object: {"now": ms, "tools": [...], "sessions": [...]}. Sources:
  Claude Code  ~/.claude/projects/*/*.jsonl  (custom-title / agent-name, cwd, model, usage)
  OpenCode     ~/.local/share/opencode/opencode.db  (session_v2, else session)
  Kilo         ~/.local/share/kilo/kilo.db  (session)
  Goose        ~/.local/share/goose/sessions/sessions.db  (sessions)
  Amp          only installed / running (its sessions live online)
  Codex, Gemini  only installed / running for now (not on the owner's machine to check their session files)
Tested in quickshell/tests/test_agent_sessions.py with fake homes."""
import json
import os
import shutil
import sqlite3
import sys
import time
from datetime import datetime, timezone
from pathlib import Path

TOOLS = [("claude", "Claude Code"), ("opencode", "OpenCode"), ("kilo", "Kilo"), ("goose", "Goose"), ("amp", "Amp"),
         ("codex", "Codex"), ("gemini", "Gemini")]
PER_TOOL = 12          # newest sessions read per tool
CLAUDE_DAYS = 14       # Claude Code session files touched in the last two weeks


def now_ms():
    return int(time.time() * 1000)


def short_model(m):
    """'{"id":"nvidia/nemotron-3:free",...}' or 'anthropic/claude-sonnet-4' -> 'nemotron-3' / 'claude-sonnet-4'."""
    if not m:
        return ""
    if isinstance(m, str) and m.strip().startswith("{"):
        try:
            d = json.loads(m)
            m = d.get("id") or d.get("modelID") or d.get("model_name") or ""
        except ValueError:
            pass
    m = str(m).split("/")[-1]
    return m.split(":")[0]


def connect(path):
    if not path.is_file():
        return None
    try:
        return sqlite3.connect(f"file:{path}?mode=ro", uri=True, timeout=1)
    except sqlite3.Error:
        return None


def columns(db, table):
    try:
        return {r[1] for r in db.execute(f"pragma table_info({table})")}
    except sqlite3.Error:
        return set()


def opencode_like(path, tool):
    """OpenCode and Kilo share one layout (Kilo is built on OpenCode)."""
    db = connect(path)
    if db is None:
        return []
    out = []
    try:
        for table in ("session_v2", "session"):
            cols = columns(db, table)
            if not cols or "time_updated" not in cols:
                continue
            where = ["1=1"]
            if "parent_id" in cols:
                where.append("parent_id is null")
            if "time_archived" in cols:
                where.append("time_archived is null")
            rows = db.execute(
                f"select title, directory, model, time_updated, "
                f"coalesce(tokens_input,0)+coalesce(tokens_output,0)+coalesce(tokens_reasoning,0), cost "
                f"from {table} where {' and '.join(where)} order by time_updated desc limit {PER_TOOL}").fetchall()
            if rows:
                for title, folder, model, updated, tokens, cost in rows:
                    out.append({"tool": tool, "title": title or "Untitled session", "folder": Path(folder or "").name,
                                "model": short_model(model), "updated": int(updated or 0), "tokens": int(tokens or 0),
                                "cost": float(cost) if cost is not None else None})
                break
    except sqlite3.Error:
        pass
    finally:
        db.close()
    return out


def goose(path):
    db = connect(path)
    if db is None:
        return []
    out = []
    try:
        cols = columns(db, "sessions")
        if "updated_at" not in cols:
            return []
        where = "archived_at is null" if "archived_at" in cols else "1=1"
        for name, desc, user_name, folder, updated, tokens, cost, model in db.execute(
                "select name, description, user_set_name, working_dir, updated_at, accumulated_total_tokens, "
                f"accumulated_cost, model_config_json from sessions where {where} order by updated_at desc limit {PER_TOOL}"):
            try:
                t = datetime.strptime(str(updated)[:19], "%Y-%m-%d %H:%M:%S").replace(tzinfo=timezone.utc)
                ms = int(t.timestamp() * 1000)
            except ValueError:
                ms = 0
            title = (user_name if isinstance(user_name, str) and user_name and user_name not in ("0", "1") else "") \
                or desc or name or "Goose session"
            out.append({"tool": "goose", "title": title, "folder": Path(folder or "").name, "model": short_model(model),
                        "updated": ms, "tokens": int(tokens or 0), "cost": float(cost) if cost is not None else None})
    except sqlite3.Error:
        pass
    finally:
        db.close()
    return out


def claude_file(path):
    """One Claude Code session file: its title, folder, model and tokens (input + output + cache writes)."""
    title = agent = folder = model = ""
    tokens = 0
    with open(path, encoding="utf-8", errors="replace") as f:
        for line in f:
            if '"type"' not in line:
                continue
            try:
                d = json.loads(line)
            except ValueError:
                continue
            t = d.get("type")
            if t == "custom-title" and d.get("customTitle"):
                title = d["customTitle"]
            elif t == "agent-name" and d.get("agentName"):
                agent = d["agentName"]
            elif t in ("user", "assistant"):
                if not folder and d.get("cwd"):
                    folder = Path(d["cwd"]).name
                if t == "assistant":
                    m = d.get("message") or {}
                    model = m.get("model") or model
                    u = m.get("usage") or {}
                    tokens += int(u.get("input_tokens") or 0) + int(u.get("output_tokens") or 0) \
                        + int(u.get("cache_creation_input_tokens") or 0)
    return {"title": title or agent or "Claude Code session", "folder": folder, "model": model, "tokens": tokens}


def claude(projects, cache):
    if not projects.is_dir():
        return []
    cutoff = time.time() - CLAUDE_DAYS * 86400
    files = []
    for p in projects.glob("*/*.jsonl"):
        try:
            st = p.stat()
        except OSError:
            continue
        if st.st_mtime >= cutoff:
            files.append((st.st_mtime, st.st_size, p))
    files.sort(reverse=True)
    out = []
    for mtime, size, p in files[:PER_TOOL]:
        key = str(p)
        hit = cache.get(key)
        if hit and hit.get("mtime") == mtime and hit.get("size") == size:
            info = hit["info"]
        else:
            try:
                info = claude_file(p)
            except OSError:
                continue
            cache[key] = {"mtime": mtime, "size": size, "info": info}
        out.append({"tool": "claude", "title": info["title"], "folder": info["folder"],
                    "model": short_model(info["model"]), "updated": int(mtime * 1000),
                    "tokens": info["tokens"], "cost": None})
    return out


def running(proc=Path("/proc")):
    """How many of each agent's own processes run (children of the same agent are not counted twice)."""
    procs = {}
    for d in proc.iterdir() if proc.is_dir() else []:
        if not d.name.isdigit():
            continue
        try:
            argv = (d / "cmdline").read_bytes().split(b"\0")
            stat = (d / "stat").read_text()
            ppid = int(stat.rsplit(")", 1)[1].split()[1])
        except (OSError, ValueError, IndexError):
            continue
        # the program and its first argument (node scripts); "claude-desktop" (the desktop app) never matches "claude"
        names = [Path(a.decode(errors="replace")).name for a in argv[:2] if a]
        for key, _ in TOOLS:
            if key in names or key + ".js" in names:
                procs[int(d.name)] = (key, ppid)
                break
    counts = {key: 0 for key, _ in TOOLS}
    for pid, (key, ppid) in procs.items():
        if procs.get(ppid, (None,))[0] != key:
            counts[key] += 1
    return counts


def installed(key, home):
    extra = {"opencode": home / ".opencode/bin/opencode", "kilo": home / ".kilo/bin/kilo"}
    return bool(shutil.which(key)) or extra.get(key, Path("/nonexistent")).exists()


def collect(home, proc=Path("/proc"), cache_path=None):
    cache = {}
    if cache_path and cache_path.is_file():
        try:
            cache = json.loads(cache_path.read_text())
        except (OSError, ValueError):
            cache = {}
    share = home / ".local/share"
    sessions = (claude(home / ".claude/projects", cache)
                + opencode_like(share / "opencode/opencode.db", "opencode")
                + opencode_like(share / "kilo/kilo.db", "kilo")
                + goose(share / "goose/sessions/sessions.db"))
    sessions.sort(key=lambda s: s["updated"], reverse=True)
    counts = running(proc)
    tools = [{"key": k, "name": n, "installed": installed(k, home), "running": counts.get(k, 0)} for k, n in TOOLS]
    if cache_path:
        try:
            cache_path.parent.mkdir(parents=True, exist_ok=True)
            cache_path.write_text(json.dumps(cache))
        except OSError:
            pass
    return {"now": now_ms(), "tools": tools, "sessions": sessions}


if __name__ == "__main__":
    home = Path(os.environ.get("HOME", str(Path.home())))
    cache_dir = Path(os.environ.get("XDG_CACHE_HOME") or home / ".cache")
    json.dump(collect(home, cache_path=cache_dir / "yemi-shell/agent-sessions-cache.json"), sys.stdout)
