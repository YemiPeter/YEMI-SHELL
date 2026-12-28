// YEMI-Shell: Settings → Bar & Island → Advanced → Position and exact size (owner, 2026-12-27): where the closed island sits and
// how big it is. Beside the bar it starts as tall as the bar's button (bar/bar.js).
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "chooseisland.js" as K
import "islandpage.js" as P

Look.Section {
    id: card
    property var config: null
    property int screens: 1
    function get(k) { return config ? config.s(k) : undefined }
    function num(k, d) { const v = Number(get(k)); return isFinite(v) ? v : d }
    Look.Choice { objectName: "align"; label: "Position"; note: "Opened, it stays in the middle"
        options: P.ALIGNS; current: card.get("align") || "center"; onPicked: key => card.config.setStyle("align", key) }
    Look.Choice { objectName: "whichScreen"; visible: K.showOtherScreens(card.screens); label: "Show on screen"
        options: P.WHERES; current: card.get("where") || "focus"; onPicked: key => card.config.setStyle("where", key) }
    Look.Slider { objectName: "shift"; label: "Move sideways"; unit: "px"; from: -800; to: 800; step: 10
        value: card.num("offsetX", 0); onMoved: v => card.config.setStyle("offsetX", v) }
    Look.Slider { objectName: "closedHeight"; label: "Closed height"; unit: "px"; from: 18; to: 64; step: 1
        value: card.num("pillHeight", 26); onMoved: v => card.config.setStyle("pillHeight", v) }
    Look.Slider { objectName: "closedWidth"; label: "Smallest closed width"; unit: "px"; from: 60; to: 420; step: 4
        value: card.num("pillMin", 92); onMoved: v => card.config.setStyle("pillMin", v) }
}
