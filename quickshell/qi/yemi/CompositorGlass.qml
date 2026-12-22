// YEMI-Shell: the Mac style's glass, done by Hyprland (logic in compositorglass.js). Lives in
// QuickintoshRoot, so it runs only while the Mac style (Flags.barStyle "quickintosh") is on:
// it sends the layer rules and blur size for Flags.qiGlassMode / qiGlassOpacity / qiGlassFrost,
// sends them again after a Hyprland config reload (which drops live rules), and switches them
// off when the style closes.
//
//   qs ipc call qiGlass toggle | frosted | clear | up | down | opacity 0.5 | frost 10 | edge | status
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../../singletons" as QsSingletons
import "compositorglass.js" as CG

Scope {
    id: root

    readonly property string mode: CG.normMode(QsSingletons.Flags.qiGlassMode)
    readonly property real opacity: CG.clampOpacity(QsSingletons.Flags.qiGlassOpacity)
    readonly property int frost: CG.clampFrost(QsSingletons.Flags.qiGlassFrost)
    readonly property string signature: mode + "|" + opacity + "|" + frost
    readonly property bool hyprland: (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "") !== ""

    property bool fresh: true
    property string lastError: ""
    property string pendingLua: ""

    function apply() {
        if (!root.hyprland || !QsSingletons.Flags.loaded) return
        root.send(CG.applyLua(root.mode, root.opacity, root.frost, root.fresh, Date.now()))
        root.fresh = false
    }

    function send(lua) {
        if (hyprEval.running) { root.pendingLua = lua; return }
        hyprEval.command = ["hyprctl", "eval", lua]
        hyprEval.running = true
    }

    onSignatureChanged: debounce.restart()
    Component.onCompleted: debounce.restart()
    // The style is closing: rules off and the owner's blur size back. Detached, since this
    // object (and its Process) is going away.
    Component.onDestruction: if (root.hyprland) Quickshell.execDetached(["hyprctl", "eval", CG.offLua()])

    Timer { id: debounce; interval: 150; onTriggered: root.apply() }

    Process {
        id: hyprEval
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim()
                root.lastError = out === "ok" || out === "" ? "" : out
                if (root.lastError !== "") console.warn("[qiGlass] hyprctl eval: " + root.lastError)
            }
        }
        onExited: if (root.pendingLua !== "") { const l = root.pendingLua; root.pendingLua = ""; root.send(l) }
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") { root.fresh = true; debounce.restart() }
        }
    }

    IpcHandler {
        target: "qiGlass"
        function toggle(): string { QsSingletons.Flags.qiGlassMode = root.mode === "clear" ? "frosted" : "clear"; return status() }
        function frosted(): string { QsSingletons.Flags.qiGlassMode = "frosted"; return status() }
        function clear(): string { QsSingletons.Flags.qiGlassMode = "clear"; return status() }
        function up(): string { QsSingletons.Flags.qiGlassOpacity = CG.stepOpacity(root.opacity, 1); return status() }
        function down(): string { QsSingletons.Flags.qiGlassOpacity = CG.stepOpacity(root.opacity, -1); return status() }
        function opacity(value: real): string { QsSingletons.Flags.qiGlassOpacity = CG.clampOpacity(value); return status() }
        function frost(value: int): string { QsSingletons.Flags.qiGlassFrost = CG.clampFrost(value); return status() }
        function edge(): string { QsSingletons.Flags.qiGlassEdge = !QsSingletons.Flags.qiGlassEdge; return status() }
        function status(): string {
            return JSON.stringify({ mode: root.mode, opacity: root.opacity, frost: root.frost,
                edge: QsSingletons.Flags.qiGlassEdge, hyprland: root.hyprland, error: root.lastError })
        }
    }
}
