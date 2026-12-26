pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// YEMI-Shell: the island's capture tools (owner, 2026-12-26), with the native tools only, so no second overlay
// opens over the island (the Quickintosh capture overlay did, and needed Esc to leave):
//   record  scripts/screen-record.sh (slurp + wf-recorder); rosa's recording pill shows it while it runs
//   colour  hyprpicker: one click on any pixel, copied as #RRGGBB
//   text    slurp + grim + tesseract: drag a box, its words are copied
// It lives here, not in the island card, so a pick or a grab finishes after the island has folded away.
// Recent colours and grabs are kept while the shell runs.
Singleton {
    id: root

    readonly property string recorder: Quickshell.shellDir + "/scripts/screen-record.sh"
    property bool recordSound: false
    property string lastRecording: ""

    property var colors: []          // newest first, at most 8
    property var texts: []           // newest first, at most 5
    readonly property string lastColor: colors.length ? colors[0] : ""
    readonly property string lastText: texts.length ? texts[0] : ""
    readonly property bool picking: picker.running
    readonly property bool grabbing: grabber.running
    property string grabError: ""
    property double grabAt: 0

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

    // ── text ─────────────────────────────────────────────────────
    function grabText() { console.info("[QuickTools] Grab pressed (already running: " + grabber.running + ")"); if (!grabber.running) { root.grabError = ""; grabber.running = true } }   // no wait: the picture is taken after the drag
    Process {
        id: grabber
        command: ["sh", "-c", "g=$(slurp) || exit 3; [ -n \"$g\" ] || exit 3; echo \"area $g\" >&2; grim -g \"$g\" - | tesseract - - 2>/dev/null"]
        stderr: StdioCollector { onStreamFinished: if (this.text.trim()) console.info("[QuickTools] text grab: " + this.text.trim().split("\n").slice(-3).join(" | ")) }
        stdout: StdioCollector {
            onStreamFinished: {
                var t = this.text.replace(/\f/g, "").trim()
                console.info("[QuickTools] text grab read " + t.length + " characters")
                if (t) { root.texts = root.remember(root.texts, t, 5); root.copy(t) }
            }
        }
        onRunningChanged: if (running) { root.grabAt = Date.now(); console.info("[QuickTools] text grab started") }
        onExited: code => { console.info("[QuickTools] text grab ended, code " + code + " after " + Math.round((Date.now() - root.grabAt) / 100) / 10 + " s"); if (code !== 0 && code !== 3) root.grabError = "Could not read that area" }
    }

    // the colour picker waits for the island to fold away, so it is not in the frozen picture
    Timer {
        id: delay
        property string what: ""
        interval: 350
        onTriggered: if (what === "color") picker.running = true
    }
}
