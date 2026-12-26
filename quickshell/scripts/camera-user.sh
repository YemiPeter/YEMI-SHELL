#!/bin/sh
# YEMI-Shell: which app has the camera open (its short name, one line), for apps such as browsers that open /dev/video*
# themselves and so never show up in PipeWire. Reads only; prints nothing when only the shell or PipeWire has it.
# DEV and PROC are for the tests.
for pid in $(fuser ${DEV:-/dev/video*} 2>/dev/null); do
    name=$(cat "${PROC:-/proc}/$pid/comm" 2>/dev/null) || continue
    case "$name" in quickshell*|qs|.quickshell*|pipewire*|wireplumber*|"") continue ;; esac
    echo "$name"; exit 0
done
exit 0
