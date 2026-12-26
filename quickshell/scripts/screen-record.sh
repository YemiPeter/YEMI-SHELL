#!/usr/bin/env bash
# YEMI-Shell: screen recording for the island's Extensions (owner, 2026-12-26: the Quickintosh capture overlay
# opened a second island on top of the first). Uses the native tools only: slurp to drag an area, wf-recorder to
# record. While it records, wf-recorder's process id sits in rosa's pid file, so rosa's own recording pill on the
# island (rosa/services/Recorder.qml) shows the red dot and the time, and its Stop works.
#   screen-record.sh start area|screen [sound]   start (area: drag a box; screen: the screen you are on)
#   screen-record.sh stop                        stop and save
#   screen-record.sh toggle area|screen [sound]  start, or stop when recording
#   screen-record.sh status                      prints "recording <file>" or "idle <last file>"
# Files: ~/Videos/Screen recording <date> <time>.mp4
set -u
state="${XDG_STATE_HOME:-$HOME/.local/state}/nixos-rice"
pidfile="$state/wf-recorder.pid"
lastfile="$state/wf-recorder.last"
mkdir -p "$state"

running() { [ -s "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; }

stop() {
    if running; then
        kill -INT "$(cat "$pidfile")" 2>/dev/null
        for _ in $(seq 1 30); do running || break; sleep 0.1; done
    fi
    rm -f "$pidfile"
}

start() {
    running && return 0
    mode="${1:-area}"; sound="${2:-}"
    dir="$HOME/Videos"; mkdir -p "$dir"
    file="$dir/Screen recording $(date '+%Y-%m-%d %H-%M-%S').mp4"
    args=(-f "$file")
    if [ "$mode" = "area" ]; then
        sleep 0.35                               # let the island fold away first
        geom="$(slurp 2>/dev/null)" || exit 1    # Esc in slurp: nothing recorded
        [ -n "$geom" ] || exit 1
        args+=(-g "$geom")
    else
        out="$(hyprctl monitors -j 2>/dev/null | python3 -c 'import json,sys; m=[x for x in json.load(sys.stdin) if x.get("focused")]; print(m[0]["name"] if m else "")' 2>/dev/null)"
        [ -n "$out" ] && args+=(-o "$out")
    fi
    if [ "$sound" = "sound" ]; then
        sink="$(pactl get-default-sink 2>/dev/null)"
        [ -n "$sink" ] && args+=("--audio=$sink.monitor")
    fi
    printf '%s\n' "$file" > "$lastfile"
    wf-recorder "${args[@]}" >/dev/null 2>&1 &
    echo $! > "$pidfile"
    disown
}

case "${1:-}" in
    start)  start "${2:-area}" "${3:-}" ;;
    stop)   stop ;;
    toggle) if running; then stop; else start "${2:-area}" "${3:-}"; fi ;;
    status) if running; then echo "recording $(cat "$lastfile" 2>/dev/null)"; else echo "idle $(cat "$lastfile" 2>/dev/null)"; fi ;;
    *) echo "usage: $0 start area|screen [sound] | stop | toggle area|screen [sound] | status" >&2; exit 2 ;;
esac
