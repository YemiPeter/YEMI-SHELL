pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Backups for the compositor config files the Settings screens edit in place.
 *
 * Each such screen calls `backup([...paths])` when it opens, BEFORE the user
 * can change anything, so nothing about how or when a screen writes (or
 * reloads right after writing) is delayed. The work is done by
 * scripts/config-backup.sh, one job at a time; see that file for the layout
 * and the undo / restore-original semantics.
 *
 * `files` lists what exists for the running compositor, for the restore UI.
 */
Singleton {
    id: root

    readonly property string rice: Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")
    readonly property string script: rice + "/quickshell/scripts/config-backup.sh"

    readonly property var hyprFiles: [
        { label: "Keybinds",     path: rice + "/hypr/modules/binds.lua" },
        { label: "Input",        path: rice + "/hypr/modules/input.lua" },
        { label: "Environment",  path: rice + "/hypr/modules/env.lua" },
        { label: "Autostart",    path: rice + "/hypr/modules/autostart.lua" },
        { label: "Look",         path: rice + "/hypr/modules/decoration.lua" },
        { label: "Monitors",     path: rice + "/hypr/modules/monitors.lua" },
        { label: "Idle & lock",  path: rice + "/hypr/hypridle.conf" }
    ]
    readonly property var niriFiles: [
        { label: "Keybinds",     path: rice + "/niri/config.d/70-binds.kdl" },
        { label: "Input",        path: rice + "/niri/config.d/10-input-and-cursor.kdl" },
        { label: "Idle & lock",  path: rice + "/hypr/hypridle.conf" }
    ]
    readonly property var files: (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase().indexOf("niri") >= 0
        ? niriFiles : hyprFiles

    /// Emitted when a job ends. action: "backup" | "undo" | "restore".
    signal finished(string action, string path, bool ok, string message)

    property var _queue: []
    property var _job: null

    function backup(paths) {
        for (var i = 0; i < paths.length; i++)
            root._enqueue("backup", paths[i]);
    }

    /// Restore the newest earlier version (a second undo is a redo).
    function undo(path) { root._enqueue("undo", path); }

    /// Restore the first copy ever taken, i.e. the file as it was shipped.
    function restoreOriginal(path) { root._enqueue("restore", path); }

    function _enqueue(action, path) {
        _queue.push({ action: action, path: path });
        _next();
    }

    function _next() {
        if (_job !== null || _queue.length === 0)
            return;
        _job = _queue.shift();
        var args = _job.action === "restore" ? ["restore", _job.path, "original"] : [_job.action, _job.path];
        // One stdout line "exitcode|message", so the result never depends on
        // the order Process reports exit and stream end.
        proc.command = ["sh", "-c", 'out=$(bash "$@" 2>&1); echo "$?|$out"', "_", root.script].concat(args);
        proc.running = true;
    }

    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                var job = root._job;
                root._job = null;
                if (job) {
                    var line = this.text.trim();
                    var cut = line.indexOf("|");
                    var code = cut < 0 ? 1 : parseInt(line.substring(0, cut));
                    var msg = cut < 0 ? line : line.substring(cut + 1);
                    if (code !== 0 && job.action === "backup")
                        console.warn("[ConfigBackup] backup of", job.path, "failed:", msg);
                    root.finished(job.action, job.path, code === 0, msg);
                }
                root._next();
            }
        }
    }
}
