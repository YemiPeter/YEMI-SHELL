#!/usr/bin/env bash
# YEMI-Shell: screen recording for the island's Extensions (owner, 2026-12-26: the YEMI SHELL capture overlay
# opened a second island on top of the first). Uses the native tools only: slurp to drag an area, wf-recorder to
# record. While it records, wf-recorder's process id sits in rosa's pid file, so rosa's own recording pill on the
# island (rosa/services/Recorder.qml) shows the red dot and the time, and its Stop works.
#   screen-record.sh start area|screen [sound]   start (area: drag a box; screen: the screen you are on)
#   screen-record.sh stop                        stop and save
#   screen-record.sh pause | resume              a pause that is not in the video: wf-recorder has none of its own, so each part is
#                                                its own file and "stop" joins them (ffmpeg, nothing is encoded again)
#   screen-record.sh toggle area|screen [sound]  start, or stop when recording
#   screen-record.sh status                      prints "recording <file>" or "idle <last file>"
# Files: ~/Videos/Screen recording <date> <time>.mp4
set -u
state="${XDG_STATE_HOME:-$HOME/.local/state}/nixos-rice"
pidfile="$state/wf-recorder.pid"
lastfile="$state/wf-recorder.last"
argsfile="$state/wf-recorder.args"               # how it was started, one word a line
partsfile="$state/wf-recorder.parts"             # the parts so far, one file a line
pausefile="$state/wf-recorder.paused"            # there while it is paused
mkdir -p "$state"

running() { [ -s "$pidfile" ] && kill -0 "$(cat "$pidfile")" 2>/dev/null; }

quit() {                                         # end this part; wf-recorder closes its file itself
    if running; then
        kill -INT "$(cat "$pidfile")" 2>/dev/null
        for _ in $(seq 1 30); do running || break; sleep 0.1; done
    fi
}

stop() {
    quit
    join
    rm -f "$pidfile" "$pausefile" "$partsfile" "$argsfile"
}

join() {                                         # the parts to one video, under the name it was started with
    [ -s "$partsfile" ] && [ "$(wc -l < "$partsfile")" -gt 1 ] || return 0
    file="$(cat "$lastfile")"; list="$state/wf-recorder.join"
    while IFS= read -r part; do [ -s "$part" ] && printf "file '%s'\n" "$(printf %s "$part" | sed "s/'/'\\\\''/g")"; done < "$partsfile" > "$list"
    if ffmpeg -nostdin -loglevel error -y -f concat -safe 0 -i "$list" -c copy "$file.joined.mp4"; then
        mv -f "$file.joined.mp4" "$file"
        while IFS= read -r part; do [ "$part" = "$file" ] || rm -f "$part"; done < "$partsfile"
    else
        rm -f "$file.joined.mp4"                 # the parts stay beside the first one: nothing recorded is lost
    fi
    rm -f "$list"
}

pause() {
    running && [ ! -e "$pausefile" ] || return 0
    date +%s > "$pausefile"                      # first, so the shell sees a pause and not an end
    quit
}

resume() {
    [ -e "$pausefile" ] && [ -e "$argsfile" ] || return 0
    file="$(cat "$lastfile")"; n="$(wc -l < "$partsfile")"; part="${file%.mp4}.part$((n + 1)).mp4"
    args=(); while IFS= read -r word; do args+=("$word"); done < "$argsfile"
    printf '%s\n' "$part" >> "$partsfile"
    wf-recorder -f "$part" "${args[@]}" >/dev/null 2>&1 &
    echo $! > "$pidfile"
    disown
    rm -f "$pausefile"
}

start() {
    running && return 0
    [ -e "$pausefile" ] && stop
    mode="${1:-area}"; sound="${2:-}"
    dir="$HOME/Videos"; mkdir -p "$dir"
    file="$dir/Screen recording $(date '+%Y-%m-%d %H-%M-%S').mp4"
    args=()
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
    printf '%s\n' "$file" > "$partsfile"
    printf '%s\n' "${args[@]}" > "$argsfile"; [ "${#args[@]}" -gt 0 ] || : > "$argsfile"
    rm -f "$pausefile"
    wf-recorder -f "$file" "${args[@]}" >/dev/null 2>&1 &
    echo $! > "$pidfile"
    disown
}

case "${1:-}" in
    start)  start "${2:-area}" "${3:-}" ;;
    stop)   stop ;;
    pause)  pause ;;
    resume) resume ;;
    toggle) if running || [ -e "$pausefile" ]; then stop; else start "${2:-area}" "${3:-}"; fi ;;
    status) if [ -e "$pausefile" ]; then echo "paused $(cat "$lastfile" 2>/dev/null)"; elif running; then echo "recording $(cat "$lastfile" 2>/dev/null)"; else echo "idle $(cat "$lastfile" 2>/dev/null)"; fi ;;
    *) echo "usage: $0 start area|screen [sound] | stop | pause | resume | toggle area|screen [sound] | status" >&2; exit 2 ;;
esac
