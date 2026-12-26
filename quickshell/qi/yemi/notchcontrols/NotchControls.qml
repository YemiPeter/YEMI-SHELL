// YEMI-Shell: rosa's page 13 as the Display, Volume or Power card (owner, 2026-12-26; Extensions opens it on one of
// them). `kind` picks the card; the page sits 16 px in like the other pages, so it is nudged to an even 22.
import QtQuick
import "../notchhome/notchhome.js" as NH
import "notchcontrols.js" as N

Item {
    id: ctl
    objectName: "notchControls"
    property real u: 1
    property string kind: "display"
    readonly property var wantSize: N.size(u)
    transform: Translate { y: NH.FRAME_NUDGE }
    NotchDisplay { anchors.fill: parent; u: ctl.u; visible: N.normKind(ctl.kind) === "display" }
    NotchVolume { anchors.fill: parent; u: ctl.u; visible: N.normKind(ctl.kind) === "volume" }
    PowerCard { anchors.fill: parent; u: ctl.u; visible: N.normKind(ctl.kind) === "power" }
}
