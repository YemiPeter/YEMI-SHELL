#!/usr/bin/env bash
# The island's AI page (qi/yemi/notchai/NotchAi.qml; owner, 2026-12-26): it loads against the real shell, reads a
# sample Claude usage file and sample agent sessions (Claude Code, Kilo, OpenCode, Goose) in a throwaway home with
# the real reader (scripts/agent-sessions.py), shows A (sessions) by default with Claude's 5-hour %, the sessions
# newest first, then B (agents) and C (today) through Flags.islandAiLook (in a throwaway state folder). Checks
# that rosa's page 9 is this page (patch rosaai). SHOT=<dir> saves each look.
#   bash quickshell/tests/qml/notchai.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
h="$tmp/home"
mkdir -p "$tmp/state" "$h/.cache/yemi-shell"
python3 - "$h" <<'PY'
import json, sqlite3, sys, time
from pathlib import Path
h = Path(sys.argv[1]); now = time.time()
(h / ".cache/yemi-shell/claude-usage.json").write_text(json.dumps({"rate_limits": {
    "five_hour": {"used_percentage": 95, "resets_at": int(now + 72 * 60)},
    "seven_day": {"used_percentage": 35, "resets_at": int(now + 3 * 86400)}}, "saved_at": int(now)}))
def oc(path, table, rows):
    path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(path)
    db.execute(f"create table {table} (id text, parent_id text, title text, directory text, model text, cost real, tokens_input int, "
               "tokens_output int, tokens_reasoning int, time_updated int, time_archived int)")
    db.executemany(f"insert into {table} values (?,?,?,?,?,?,?,?,?,?,?)", rows); db.commit(); db.close()
ms = int(now * 1000)
oc(h / ".local/share/kilo/kilo.db", "session", [("k1", None, "Fix wallpaper sync", "/x/skwd-wall", '{"id":"x/sonnet-5.5"}', 0.5, 40000, 24000, 0, ms - 12 * 60000, None)])
oc(h / ".local/share/opencode/opencode.db", "session_v2", [("o1", None, "Pill animations", "/x/yemi-shell", '{"id":"x/deepseek-v4.1"}', 1.34, 30000, 11000, 0, ms - 3600000, None)])
p = h / ".claude/projects/-x-yemi"; p.mkdir(parents=True)
(p / "s.jsonl").write_text("\n".join(json.dumps(l) for l in [
    {"type": "custom-title", "customTitle": "Island Storage page"},
    {"type": "assistant", "cwd": "/x/yemi-shell", "message": {"model": "claude-opus-5-5", "usage": {"input_tokens": 120000, "output_tokens": 62000}}}]) + "\n")
PY
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "singletons" as QsS
import "qi/yemi/notchai" as NAx
import "qi/yemi/notchai/notchai.js" as A
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: A.WIDTH; implicitHeight: A.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: A.WIDTH; height: A.HEIGHT; color: "#17181b"
            NAx.NotchAi { id: page; x: 22; y: 16; width: A.WIDTH - 44; height: A.HEIGHT - 44 } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = (item.children || []);
        if (item.contentItem) kids = kids.concat([item.contentItem]);
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    property var bad: []
    property int step: 0
    property var steps: [
        () => { QsS.Flags.islandAiLook = "sessions" },
        () => {}, () => {},
        () => {
            if (!find(page, "aiLook-sessions")) bad.push("A is not the default look");
            if (!page.loaded) bad.push("the reader gave nothing");
            var titles = page.sessions.map(s => s.title);
            if (JSON.stringify(titles) !== JSON.stringify(["Island Storage page", "Fix wallpaper sync", "Pill animations"])) bad.push("sessions " + titles);
            if (find(page, "aiSession").text !== "95%") bad.push("5-hour " + find(page, "aiSession").text);
            if (page.usage.sessionLine.indexOf("Resets in 1 h 1") !== 0) bad.push("reset " + page.usage.sessionLine);
            if (find(page, "aiSessionList").count !== 3) bad.push("rows " + find(page, "aiSessionList").count);
        },
        () => snap("ai-sessions"),
        () => { QsS.Flags.islandAiLook = "agents" },
        () => { if (!find(page, "aiLook-agents") || !find(page, "aiAgentCards")) bad.push("B did not load") },
        () => snap("ai-agents"),
        () => { QsS.Flags.islandAiLook = "today" },
        () => { if (!find(page, "aiLook-today") || !find(page, "aiTile-1")) bad.push("C did not load");
                var d = A.today(page.raw, Date.now()); if (d.sessions !== 3) bad.push("today " + d.sessions) },
        () => snap("ai-today"),
        // the agent row: All, then the agents on the machine; a pick shows only that agent and is kept
        () => { QsS.Flags.islandAiLook = "sessions"; QsS.Flags.islandAiAgent = "" },
        () => {
            if (!find(page, "aiChip-all")) bad.push("no All button");
            if (page.agent !== "") bad.push("not All at the start: " + page.agent);
            var c = find(page, "aiChip-kilo"); if (!c) bad.push("no Kilo button"); else page.pick("kilo");
        },
        () => {},
        () => {
            if (QsS.Flags.islandAiAgent !== "kilo") bad.push("the pick is not kept");
            if (find(page, "aiSessionList").count !== 1) bad.push("Kilo rows " + find(page, "aiSessionList").count);
            if (find(page, "aiClaude")) bad.push("Claude card still shows for Kilo");
            var n = find(page, "aiAgentName"); if (!n || n.text !== "Kilo") bad.push("agent card " + (n && n.text));
        },
        () => snap("ai-kilo"),
        () => { QsS.Flags.islandAiLook = "today" },
        () => { var d = A.today(page.shownRaw, Date.now()); if (d.sessions !== 1) bad.push("Kilo today " + d.sessions) },
        () => snap("ai-kilo-today"),
        () => { QsS.Flags.islandAiLook = "agents" },
        () => snap("ai-kilo-agents"),
        () => { QsS.Flags.islandAiLook = "sessions"; page.pick("claude") },
        () => {},
        () => { if (!find(page, "aiClaude")) bad.push("no Claude card for Claude");
                if (find(page, "aiSessionList").count !== 1) bad.push("Claude rows " + find(page, "aiSessionList").count) },
        () => snap("ai-claude"),
        () => { QsS.Flags.islandAiAgent = "codex" },
        () => { if (page.agent !== "") bad.push("an agent not on the machine did not fall back to All") },
        () => { console.log("RESULT NOTCHAI " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 900; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
# always about one in the afternoon: just after midnight "today" would hold none of the samples
export TZ="T$(( 10#$(date -u +%H) - 13 ))"
log="$(cd "$tmp" && HOME="$h" XDG_CACHE_HOME="$h/.cache" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchai/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHAI ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHAI' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: AI page' "$d" && grep -qE '\|\| panel\.page===8 \|\| panel\.page===1( \|\| panel\.page===[0-9]+)* \|\| panel\.page===9[ )]' "$d" \
  || { echo "rosa is not patched for the AI page (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$(grep -o '9:336,' "$d" | wc -l)" = 2 ] || { echo "rosa's page 9 is not tall enough for the agent row (patch rosaaiagents)"; fail=1; }
grep -q 'objectName: "notchClaudeOpen"' "$qs_root/qi/yemi/notchhome/NotchHome.qml" || { echo "the Home Claude card does not open the AI page"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchai" || { echo "FAIL notchai"; exit 1; }
