pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// YEMI-Shell: the island's capture tools (owner, 2026-12-26), with the native tools only, so no second overlay
// opens over the island (the Quickintosh capture overlay did, and needed Esc to leave):
//   record  scripts/screen-record.sh (slurp + wf-recorder); rosa's recording pill shows it while it runs
//   colour  hyprpicker: one click on any pixel, copied as #RRGGBB
// It lives here, not in the island card, so a pick finishes after the island has folded away.
// Recent colours are kept while the shell runs.
Singleton {
    id: root

    readonly property string recorder: Quickshell.shellDir + "/scripts/screen-record.sh"
    property bool recordSound: false
    property string lastRecording: ""

    property var colors: []          // newest first, at most 8
    readonly property string lastColor: colors.length ? colors[0] : ""
    readonly property bool picking: picker.running

    property var laps: []            // stopwatch laps, newest first (extensions.js addLap)

    function copy(text) { if (text) Quickshell.execDetached(["wl-copy", "--", String(text)]) }

    // ── recording ────────────────────────────────────────────────
    function record(mode) { Quickshell.execDetached([root.recorder, "start", mode || "area", root.recordSound ? "sound" : ""]) }
    function stopRecording() { Quickshell.execDetached([root.recorder, "stop"]); last.running = false; lastDelay.restart() }
    Timer { id: lastDelay; interval: 1200; onTriggered: last.running = true }
    Process {
        id: last
        command: [root.recorder, "status"]
        stdout: StdioCollector { onStreamFinished: { var m = /^\w+ (.*)$/.exec(this.text.trim()); root.lastRecording = m ? m[1] : "" } }
    }
    function openVideos() { Quickshell.execDetached([Quickshell.shellDir + "/scripts/open-with.py", Quickshell.env("HOME") + "/Videos"]) }
    function playLast() { if (root.lastRecording) Quickshell.execDetached([Quickshell.shellDir + "/scripts/open-with.py", root.lastRecording]) }
    Component.onCompleted: last.running = true

    // ── colour ───────────────────────────────────────────────────
    function pickColor() { if (!picker.running) { delay.what = "color"; delay.restart() } }
    function remember(list, value, max) { return [value].concat(list.filter(v => v !== value)).slice(0, max) }
    Process {
        id: picker
        command: ["hyprpicker", "--format=hex", "--autocopy", "--no-fancy"]   // not --quiet: it hides the printed colour
        stdout: StdioCollector {
            onStreamFinished: {
                var c = this.text.trim().split("\n").pop().trim()
                if (/^#[0-9a-fA-F]{6}$/.test(c)) root.colors = root.remember(root.colors, c.toUpperCase(), 8)
            }
        }
    }

    // the colour picker waits for the island to fold away, so it is not in the frozen picture
    Timer {
        id: delay
        property string what: ""
        interval: 350
        onTriggered: if (what === "color") picker.running = true
    }
}
