// Remembers what was copied, for the island's Clipboard card (qi/island-shelf/backend.py reads the folder).
// It was inside the old launcher (attic/old-launcher). Same folder and same locks as before, so the history stays and
// a watcher left over from an earlier start is not doubled.
import QtQuick
import Quickshell
import Quickshell.Io

Scope {
    id: root
    readonly property string script: Quickshell.shellDir + "/qi/yemi/desktop/clip-record.sh"
    readonly property string locks: (Quickshell.env("HOME") || "") + "/.cache/quickshell"
    // the lock file needs its folder; flock gives up at once when another watcher holds it
    function watch(type, lock, kind) {
        return ["sh", "-c", 'mkdir -p "$1" && exec flock -n "$1/$2" wl-paste --type "$3" --watch bash "$4" "$5"',
                "clip-record", root.locks, lock, type, root.script, kind]
    }
    Process { running: true; command: root.watch("text", "clip_text.lock", "text") }
    Process { running: true; command: root.watch("image/png", "clip_img.lock", "image") }
}
