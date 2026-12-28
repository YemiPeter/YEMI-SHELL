// YEMI-Shell: says which expression the island's face has now, and whether the face shows at all (faces.js react(): it reacts,
// then makes way). The island tells it what it shows by itself (`own`) and what goes on (`live`), and asks for the moments
// (a notification, a timer that ended). It draws nothing; FaceView does.
import QtQuick
import "../../../singletons" as QsSingletons
import "faces.js" as F

Item {
    id: player
    objectName: "facePlayer"
    property var own: null                    // one of F.LASTING, "" for nothing, null: the island is busy with something else
    property var live: ({})                   // { music: true, dnd: false, ... }
    property string side: ""                  // "right" while the bar's controls are open there
    readonly property var scripts: F.scripts(QsSingletons.Flags.islandFaceScripts)
    property bool shown: false
    property string mood: "calm"
    property var state: F.fresh()

    function ask(event) { state = F.ask(state, event, Date.now() / 1000); turn() }
    function turn() {
        var r = F.react(state, Date.now() / 1000, own, live, scripts, side);
        state = r.state;
        if (r.shown) mood = r.face;           // hidden: it keeps its face while it fades
        shown = r.shown;
        if (r.next > 0) { again.interval = Math.max(20, r.next * 1000 + 5); again.restart() } else again.stop();
    }
    Timer { id: again; onTriggered: player.turn() }
    onOwnChanged: Qt.callLater(turn)
    onLiveChanged: Qt.callLater(turn)
    onSideChanged: Qt.callLater(turn)
    onScriptsChanged: Qt.callLater(turn)
    Component.onCompleted: turn()
}
