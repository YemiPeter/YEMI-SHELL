// YEMI-Shell: B, the split notch for power (owner's design, 2026-12-24). Plugging in, unplugging and full:
// the island barely grows, the percentage on the left of the camera, the owner's bar battery on the
// right (NotchBattery). Plugging in plays the battery's liquid pill first (the bar's "just plugged in"),
// then it settles into the teal charging battery with its shine and pulsing bolt; full shows the still
// teal battery. Reads services/PowerAlerts.qml. Rosa's pill shows it for "power" flashes (patch
// rosapowerstrip in qi/tools/qi-yemi.py).
import QtQuick
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchpower.js" as P
import "../notchwidgets" as NW

Item {
    id: strip
    objectName: "notchPowerStrip"
    property bool active: false
    readonly property var pw: QsServices.PowerAlerts
    readonly property string tone: P.batteryTone(pw.pct, pw.plugged)
    property bool justPlugged: false

    // the liquid pill plays on the plug-in itself (the strip may still be showing from the last event)
    Connections {
        target: strip.pw
        function onPlugChanged(plugged) { strip.justPlugged = plugged && !strip.pw.full; if (strip.justPlugged) settle.restart() }
        function onFullyCharged() { strip.justPlugged = false }
    }
    Timer { id: settle; interval: 1500; onTriggered: strip.justPlugged = false }

    // a bolt on a raised teal key while plugged in (pop-ups look A)
    NW.IconKey {
        id: boltKey
        visible: strip.pw.plugged
        anchors.left: parent.left; anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        size: 22
        tint: P.TEAL
        glyph: "\u{f140b}"
    }
    Text {
        objectName: "notchPowerPct"
        anchors.left: boltKey.visible ? boltKey.right : parent.left; anchors.leftMargin: 6
        anchors.verticalCenter: parent.verticalCenter
        text: strip.pw.pct + "%"
        color: strip.tone === "teal" ? P.TEAL : strip.tone === "red" ? P.RED : strip.tone === "amber" ? P.AMBER
               : QsSingletons.Theme.cream
        font.family: QsSingletons.Theme.font
        font.pixelSize: 12; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
    }
    NotchBattery {
        objectName: "notchPowerBattery"
        anchors.right: parent.right; anchors.rightMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        level: strip.pw.pct / 100
        plugged: strip.pw.plugged
        charging: strip.pw.charging
        full: strip.pw.full
        expanded: strip.justPlugged && strip.active
    }
}
