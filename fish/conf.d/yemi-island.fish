# YEMI-Shell: when a command that ran 10 seconds or more ends, the island says so (Settings → Dynamic Island → Pop-ups →
# Terminal commands). Only the command's name is sent (scripts/cmd-done.py), never the whole line: it may hold a password.
if status is-interactive; and set -q HYPRLAND_INSTANCE_SIGNATURE
    function __yemi_cmd_done --on-event fish_postexec
        set -l code $status
        set -l ms $CMD_DURATION
        test -n "$ms"; and test "$ms" -ge 10000; or return
        set -l rice (set -q RICE_HOME; and echo $RICE_HOME; or echo $HOME/.config)
        test -f "$rice/quickshell/scripts/cmd-done.py"; or return
        # the line goes through a pipe, so it never shows in the process list
        printf '%s' "$argv[1]" | command python3 "$rice/quickshell/scripts/cmd-done.py" $code (math -s0 $ms / 1000) $fish_pid >/dev/null 2>&1
    end
end
