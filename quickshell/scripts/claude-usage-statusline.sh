#!/usr/bin/env bash
# Claude Code status line for YEMI-Shell (docs/ISLAND-DASHBOARD.md, step 5: the Claude usage ring).
# Claude Code runs this with a JSON object on stdin; its `rate_limits` field holds the Claude.ai usage
# limits (five_hour and seven_day: used_percentage, resets_at). This saves only that field to
#   ${XDG_CACHE_HOME:-~/.cache}/yemi-shell/claude-usage.json
# (written whole, then renamed, so the dashboard never reads half a file) and prints a short status line:
#   "5h 58% · 7d 31%"   (or the model's name when there are no rate limits, e.g. with an API key).
# Nothing else from the input is kept. No network, no credentials.
# Set up in ~/.claude/settings.json:  "statusLine": {"type": "command", "command": "bash <this file>"}
set -u
command -v jq >/dev/null 2>&1 || { echo "Claude"; exit 0; }
input="$(cat)"
dir="${XDG_CACHE_HOME:-$HOME/.cache}/yemi-shell"
out="$dir/claude-usage.json"

limits="$(printf '%s' "$input" | jq -c '.rate_limits // empty' 2>/dev/null || true)"
if [ -n "$limits" ] && [ "$limits" != "null" ]; then
    mkdir -p "$dir"
    tmp="$(mktemp "$dir/.claude-usage.XXXXXX")"
    printf '%s' "$limits" | jq -c --argjson now "$(date +%s)" '{rate_limits: ., saved_at: $now}' > "$tmp" 2>/dev/null \
        && mv -f "$tmp" "$out" || rm -f "$tmp"
    printf '%s' "$limits" | jq -r '
        [ (if .five_hour.used_percentage != null then "5h \(.five_hour.used_percentage | round)%" else empty end),
          (if .seven_day.used_percentage != null then "7d \(.seven_day.used_percentage | round)%" else empty end) ]
        | if length > 0 then join(" · ") else "Claude" end' 2>/dev/null || echo "Claude"
else
    printf '%s' "$input" | jq -r '.model.display_name // "Claude"' 2>/dev/null || echo "Claude"
fi
