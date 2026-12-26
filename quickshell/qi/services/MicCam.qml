pragma Singleton
// YEMI-Shell (not from Quickintosh): is an app using the microphone or the camera right now, and which one? For the resting
// island's Camera or mic face (Flags.islandRestMicCam). PipeWire apps come from MediaCaptureState (it follows the user's
// privacy choices); a browser that opens the camera itself is found from the camera driver's open count, one tiny file
// every 3 seconds, and scripts/camera-user.sh only when it is open. `shown` waits a moment, so a short blip never shows.
// preview("mic" | "cam" | "both") pretends for 20 seconds: qs ipc ... call rosaIsland miccam both
import QtQuick
import Quickshell
import Quickshell.Io
import "../../singletons" as QsSingletons
import "../yemi/notchrest/notchrest.js" as R
Singleton {
    id: root
    readonly property bool enabled: QsSingletons.Flags.islandRestMicCam !== "off"
    property string directCam: ""
    property string pretend: ""
    readonly property var raw: pretend !== "" ? R.micCamPretend(pretend)
        : R.micCamInfo(PrivacyPreferences.island ? MediaCaptureState.visibleDetails : [],
            directCam !== "" && PrivacyPreferences.enabled && PrivacyPreferences.island && PrivacyPreferences.allowed({ id: directCam, kind: "camera", app: directCam }) ? directCam : "")
    readonly property bool busy: enabled && (raw.cam || raw.mic)
    property var info: ({ cam: false, mic: false, app: "", more: 0 })     // the last use, kept while the face fades out
    property bool shown: false
    onRawChanged: sync()
    onBusyChanged: sync()
    function sync() {
        if (busy) { hideSoon.stop(); info = raw; if (!shown && !showSoon.running) showSoon.start(); }
        else { showSoon.stop(); if (shown && !hideSoon.running) hideSoon.start(); }
    }
    Timer { id: showSoon; interval: 600; onTriggered: root.shown = root.busy }
    Timer { id: hideSoon; interval: 800; onTriggered: root.shown = root.busy }

    function preview(what) { pretend = ["mic", "cam", "both"].indexOf(what) >= 0 ? what : ""; if (pretend !== "") previewEnd.restart(); return pretend; }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = "" }

    // the resting face says whether a press is on its Mute key
    property var muteHit: null
    function overMute(p) { return typeof root.muteHit === "function" && root.muteHit(p) === true; }

    FileView { id: opens; path: root.enabled ? "/sys/module/uvcvideo/refcnt" : ""; printErrors: false
        onLoaded: { if (parseInt(text()) > 0) { if (!who.running) who.running = true } else root.directCam = "" }
        onLoadFailed: root.directCam = "" }
    Timer { interval: 3000; repeat: true; running: root.enabled; onTriggered: opens.reload() }
    Process { id: who; command: ["sh", Quickshell.shellPath("scripts/camera-user.sh")]
        stdout: StdioCollector { onStreamFinished: root.directCam = R.appName(text) } }
}
