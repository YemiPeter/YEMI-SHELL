// YEMI-Shell: Settings → Dynamic Island, "Advanced" (owner, 2026-12-27), closed until tapped: where the closed island sits,
// its exact size, and a reset. Rosa's hundred-odd raw controls are gone from the page (their values stay as saved).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "chooseisland.js" as K
import "islandpage.js" as P

Look.Section {
    id: card
    objectName: "yemiAdvanced"
    property var config: null
    property int screens: 1
    property bool open: false
    readonly property var lk: QsSingletons.Look
    function get(k) { return config ? config.s(k) : undefined }
    function num(k, d) { const v = Number(get(k)); return isFinite(v) ? v : d }
    component Word: Text { color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.lg; font.weight: Font.DemiBold }
    Item {
        objectName: "advancedHead"
        Layout.fillWidth: true; implicitHeight: 38
        Word { x: 4; y: 2; text: "Advanced" }
        Word { x: 4; y: 20; text: "Position, exact size, reset"; color: card.lk.textDim; font.pixelSize: card.lk.size.sm; font.weight: Font.Normal }
        Text { anchors.right: parent.right; anchors.rightMargin: 4; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0140}"; rotation: card.open ? 180 : 0
               color: card.lk.textDim; font.family: card.lk.iconFont; font.pixelSize: 20; Behavior on rotation { NumberAnimation { duration: 200 } } }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: card.open = !card.open }
        Accessible.role: Accessible.Button; Accessible.name: "Advanced"
    }
    Look.Choice { objectName: "align"; visible: card.open; Layout.fillWidth: true; label: "Position"; hint: "Opened, it stays in the middle"
        options: P.ALIGNS; current: card.get("align") || "center"; onPicked: key => card.config.setStyle("align", key) }
    Look.Choice { objectName: "whichScreen"; visible: card.open && K.showOtherScreens(card.screens); Layout.fillWidth: true; label: "Show on screen"
        options: P.WHERES; current: card.get("where") || "focus"; onPicked: key => card.config.setStyle("where", key) }
    Look.Slider { objectName: "shift"; visible: card.open; label: "Move sideways"; unit: "px"; from: -800; to: 800; step: 10
        value: card.num("offsetX", 0); onMoved: v => card.config.setStyle("offsetX", v) }
    Look.Slider { objectName: "closedHeight"; visible: card.open; label: "Closed height"; unit: "px"; from: 18; to: 64; step: 1
        value: card.num("pillHeight", 26); onMoved: v => card.config.setStyle("pillHeight", v) }
    Look.Slider { objectName: "closedWidth"; visible: card.open; label: "Smallest closed width"; unit: "px"; from: 60; to: 420; step: 4
        value: card.num("pillMin", 92); onMoved: v => card.config.setStyle("pillMin", v) }
    Rectangle {
        id: reset
        objectName: "reset"
        property bool sure: false
        visible: card.open
        Layout.fillWidth: true; implicitHeight: 60; radius: 14; color: card.lk.well
        Word { x: 14; y: 12; text: "Reset the island" }
        Word { x: 14; y: 32; width: parent.width - key.width - 40; elide: Text.ElideRight; text: "Shape, size, pop-ups, calls, animations. Not Island designs."; color: card.lk.textDim; font.pixelSize: card.lk.size.xs; font.weight: Font.Normal }
        Rectangle {
            id: key
            objectName: "resetKey"
            anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter
            width: keyWord.implicitWidth + 26; height: 30; radius: 15; color: reset.sure ? card.lk.bad : hov.hovered ? card.lk.pillHover : card.lk.pill
            Word { id: keyWord; anchors.centerIn: parent; text: reset.sure ? "Tap again" : "Reset"; color: reset.sure ? "white" : card.lk.text; font.pixelSize: card.lk.size.md }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: { if (reset.sure) { reset.sure = false; card.config.reset() } else { reset.sure = true; calm.restart() } } }
            Accessible.role: Accessible.Button; Accessible.name: reset.sure ? "Tap again to reset the island" : "Reset the island"
        }
        Timer { id: calm; interval: 4000; onTriggered: reset.sure = false }
    }
    onOpenChanged: reset.sure = false
}
