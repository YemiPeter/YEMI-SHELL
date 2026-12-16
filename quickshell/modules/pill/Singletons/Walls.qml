pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.compositor
import "." as LocalSingletons
import "../../../singletons" as QsSingletons

/**
 * Wallpaper bridge: keeps a warm in-memory snapshot of the wallpaper dir
 * ($RICE_WALLPAPERS, default ~/Pictures/Wallpapers) so
 * the wallpaper strip opens instantly without shelling out on demand. A
 * refresh first runs the thumbnail script (generating missing 512px previews
 * and pruning ones whose source is gone), then re-lists the directory
 * newest-first and finally re-reads the state file set-wallpaper.sh maintains,
 * so `current` always names the wallpaper on screen. Thumbnails land before
 * the list so strip delegates never bind to a not-yet-existing file; a
 * refresh arriving while the pipeline runs sets `pending` and replays once
 * the state lands. Applying routes through set-wallpaper.sh so the picker
 * shares the exact paint, palette and state path with the random keybind.
 *
 * Entries are plain objects: { path, name, mtime, thumb } where path is the
 * absolute source file, mtime its modification time in epoch seconds and
 * thumb the absolute path of the cached preview png.
 */
Singleton {
    id: root

    property var entries: []
    readonly property int count: entries.length
    property string current: ""
    property bool pending: false

    readonly property string wpDir: Quickshell.env("RICE_WALLPAPERS") || (Quickshell.env("HOME") + "/Pictures/Wallpapers")
    readonly property string thumbDir: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/quickshell-wp-thumbs/"
    readonly property string thumbScript: (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts/wallpaper-thumbs.sh"
    // Single compositor-aware dispatcher (set-wallpaper.sh). Resolved against
    // RICE_HOME with a real fallback so Niri — which has no hypr/ dir — still
    // finds it. The compositor is passed in explicitly (never re-detected).
    readonly property string setScript: (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts/set-wallpaper.sh"
    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/quickshell-wallpaper"

    /**
     * Outcome of the last wallpaper change, written by set-wallpaper.sh to
     * ~/.local/state/quickshell/wallpaper-status.json: { level: ok|warn|fail,
     * code, message, hint }. A missing file means nothing has gone wrong.
     * The Wallpaper screen shows it as a banner; `problem` is true for warn/fail.
     */
    readonly property string statusFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/quickshell/wallpaper-status.json"
    property var status: ({ level: "ok", code: "", message: "", hint: "" })
    readonly property bool problem: status.level !== "ok" && (status.message || "").length > 0

    function _readStatus() {
        var raw = statusView.text();
        try {
            var s = raw && raw.length ? JSON.parse(raw) : null;
            root.status = (s && typeof s === "object" && s.level) ? s : { level: "ok", code: "", message: "", hint: "" };
        } catch (e) {
            root.status = { level: "ok", code: "", message: "", hint: "" };
        }
    }

    FileView {
        id: statusView
        path: root.statusFile
        watchChanges: true
        printErrors: false
        onLoaded: root._readStatus()
        onLoadFailed: root.status = { level: "ok", code: "", message: "", hint: "" }
        onFileChanged: reload()
    }

    /// Try the current pick again (after the user fixed what the banner said).
    function retry() {
        if (current.length > 0)
            apply(current);
        else
            refresh();
    }

    function refresh() {
        if (thumbProc.running || listProc.running || stateProc.running) {
            pending = true;
            return;
        }
        thumbProc.running = true;
    }

    /**
     * set-wallpaper.sh blocks through the whole paint + color pipeline,
     * easily 1-2s; a pick landing in that window used to be silently
     * swallowed. Now the newest request is queued and replayed once the
     * running paint exits, so rapid iteration converges on the last pick.
     */
    property string queuedApply: ""
    property string lastAppliedPath: ""

    function apply(path) {
        if (applyProc.running) {
            queuedApply = path;
            return;
        }
        root.lastAppliedPath = path;
        // Arm the notification allow-flag so this explicit change still toasts
        // even inside the startup grace window.
        LocalSingletons.Notifs.pendingWallpaperNotifications++;
        applyProc.command = ["bash", root.setScript, Compositor.runningCompositor, "set", path];
        applyProc.running = true;
    }

    function trash(path) {
        trashProc.command = ["gio", "trash", path];
        trashProc.running = true;
        var kept = [];
        for (var i = 0; i < entries.length; i++)
            if (entries[i].path !== path)
                kept.push(entries[i]);
        entries = kept;
    }

    Process {
        id: trashProc
        onExited: function(exitCode) {
            if (exitCode !== 0)
                root.refresh();
        }
    }

    Process {
        id: thumbProc
        command: ["sh", root.thumbScript]
        onExited: listProc.running = true
    }

    Process {
        id: listProc
        command: ["sh", "-c", "find \"$1\" -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.gif' -o -iname '*.mp4' -o -iname '*.webm' -o -iname '*.mkv' -o -iname '*.mov' \\) -printf '%T@\\t%p\\n' | sort -rn", "_", root.wpDir]
        stdout: StdioCollector {
            onStreamFinished: {
                var lines = this.text.split("\n");
                var out = [];
                for (var i = 0; i < lines.length; i++) {
                    var tab = lines[i].indexOf("\t");
                    if (tab < 1)
                        continue;
                    var path = lines[i].substring(tab + 1);
                    var name = path.substring(path.lastIndexOf("/") + 1);
                    out.push({
                        path: path,
                        name: name,
                        mtime: parseFloat(lines[i].substring(0, tab)),
                        thumb: root.thumbDir + name + ".png"
                    });
                }
                // A no-op refresh used to reassign `entries` unconditionally,
                // resetting the strip's model on every open — every visible
                // tile was torn down and its thumbnail re-decoded from disk
                // mid-morph (the recurring blank-thumb flash). Skip the
                // assignment when the listing is identical (paths + mtimes).
                var old = root.entries;
                var same = old.length === out.length;
                for (var i = 0; same && i < out.length; i++)
                    same = old[i].path === out[i].path && old[i].mtime === out[i].mtime;
                if (!same)
                    root.entries = out;
                stateProc.running = true;
            }
        }
    }

    Process {
        id: stateProc
        command: ["sh", "-c", "cat \"$1\" 2>/dev/null || true", "_", root.stateFile]
        stdout: StdioCollector {
            onStreamFinished: {
                root.current = this.text.trim();
                if (root.pending) {
                    root.pending = false;
                    Qt.callLater(root.refresh);
                }
            }
        }
    }

    Process {
        id: applyProc
        onExited: function(exitCode) {
                // The dispatcher already ran the single color writer (after-wall.sh);
                // just refresh the in-memory current from the state file.
                if (exitCode === 0) {
                    stateProc.running = true
                } else if (!root.queuedApply.length) {
                    stateProc.running = true   // only run directly if apply failed
                }

                if (root.queuedApply.length) {
                    var next = root.queuedApply;
                    root.queuedApply = "";
                    root.lastAppliedPath = next;
                    applyProc.command = ["bash", root.setScript, Compositor.runningCompositor, "set", next];
                    applyProc.running = true;
                    return;
                }
            }
    }

    Process {
        id: afterWallProc
        property string wallPath: ""
        property string mood: QsSingletons.Flags.systemMood
        command: ["bash",
                  (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts/after-wall.sh",
                  mood,
                  wallPath]
        onExited: stateProc.running = true
    }

    // ── skwd-picker return path ──────────────────────────────────────────────
    // $mod+Shift+W opens skwd's OWN picker, which never touches
    // set-wallpaper.sh. Without this watcher such a pick repainted the
    // wallpaper but left the state file and the whole palette stale — skwd
    // still emits skwd.wall.applied, so skwd-wall-sync.sh consumes that event,
    // writes the state file and re-runs the single color writer. Idempotent
    // with the dispatcher: picks that DID go through set-wallpaper.sh produce
    // the same path, so the sync script sees no change and skips re-theming.
    // Is skwd installed at all? Without it the sync watcher below would exit
    // at once and be restarted every 2 s forever.
    property bool skwdPresent: false
    Process {
        id: skwdCheck
        command: ["sh", "-c", "command -v skwd-helm >/dev/null 2>&1"]
        running: true
        onExited: (code) => root.skwdPresent = (code === 0)
    }

    Process {
        id: skwdSyncProc
        // Runs on both compositors: skwd's own picker ($mod+Shift+W) bypasses
        // set-wallpaper.sh, so this watcher is the only thing that propagates
        // such a pick into the state file and the color pipeline.
        running: root.skwdPresent && (Compositor.isHyprland || Compositor.isNiri)
        command: ["bash", (Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell/scripts/skwd-wall-sync.sh"]
        onExited: skwdSyncRestart.start()
    }

    Timer {
        id: skwdSyncRestart
        interval: 2000
        onTriggered: if (!skwdSyncProc.running) skwdSyncProc.running = true
    }

    Component.onCompleted: {
        refresh();
    }

    // ── Hyprland startup self-heal ───────────────────────────────────────────
    // The login paint is done by autostart.lua's detached `set-wallpaper.sh
    // hyprland init`, which now waits out skwd-walld's slow session detection
    // (~56s at boot) before applying. (hide-wallpaper sync removed)
    // on Hyprland nothing here previously noticed if that init had failed —
    // the session simply kept a bare desktop until the user re-picked.
    //
    // One best-effort "restore" once skwd's helm IPC answers, which is idempotent
    // with the init (both re-apply the same state-file pick; skwd treats a
    // repeat apply of the current wallpaper as a no-op). Cheap insurance, and
    // it converges the desktop on the last pick if init lost the race for any
    // reason. Runs once per shell start, not on a timer.
    Process {
        id: hyprStartupRestore
        running: Compositor.isHyprland
        command: ["bash", "-c",
                  "command -v skwd-helm >/dev/null 2>&1 || exec bash \"$2\" hyprland init; " +
                  "S=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/skwd-wall-v2/wall.sock\"; " +
                  "for i in $(seq 1 180); do [ -S \"$S\" ] && break; sleep 0.5; done; " +
                  "P=$(cat \"$1\" 2>/dev/null); " +
                  "if [ -n \"$P\" ] && [ -f \"$P\" ]; then " +
                  "  exec bash \"$2\" hyprland restore \"$P\"; " +
                  "else " +
                  "  exec bash \"$2\" hyprland init; " +
                  "fi",
                  "_", root.stateFile, root.setScript]
    }

    // ── Niri startup self-heal ───────────────────────────────────────────────
    // On Niri, skwd owns the visible wallpaper and is the source of truth, but
    // the shell's state file + color pipeline may lag behind (e.g. a pick made
    // through skwd's own picker before the sync watcher was running, or a prior
    // session). Once skwd's helm IPC answers, align the state file + colors to
    // skwd's current pick so the Backdrop and the theme match what's on screen.
    // Idempotent: if state already matches skwd's current pick, nothing runs.
    Process {
        id: niriStartupSync
        running: Compositor.isNiri
        command: ["bash", "-c",
                  "command -v skwd-helm >/dev/null 2>&1 || exec bash \"$2\" niri init; " +
                  "S=\"${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/skwd-wall-v2/wall.sock\"; " +
                  "for i in $(seq 1 180); do [ -S \"$S\" ] && skwd-helm current >/dev/null 2>&1 && break; sleep 0.5; done; " +
                  "P=$(skwd-helm current 2>/dev/null | cut -f2); " +
                  "[ -n \"$P\" ] && [ -f \"$P\" ] || exit 0; " +
                  "STATE=$(cat \"$1\" 2>/dev/null); " +
                  "[ \"$STATE\" = \"$P\" ] && exit 0; " +
                  "exec bash \"$2\" niri set \"$P\"; ",
                  "_", root.stateFile, root.setScript]
    }


    Process {
        id: stateWriteProc

        property string wallPath: ""
        command: ["sh", "-c", "mkdir -p \"$(dirname \"$1\")\" && printf '%s\\n' \"$2\" > \"$1\"", "_", root.stateFile, wallPath]
    }
}
