// YEMI-Shell: one live activity as a full lifted card (the Live activities page: a list row opened in layout
// B, the big card in layout C; owner, 2026-12-25): its icon and name on top; on the left a ring with the time
// or value inside (or the music's artwork, or the value in big type); on the right a line about it (when it
// ends, what plays) and its keys, large. `item` is one of notchlive.js build()'s activities.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchlive.js" as L
import "../../../singletons" as QsSingletons

NW.LiftCard {
    id: hero
    property var item: null
    property color accent: "white"
    signal action(string key)
    readonly property bool ringed: !!item && item.progress >= 0 && item.kind !== "music"
    readonly property bool art: !!item && item.kind === "music"     // its artwork, or a music tile without one
    readonly property bool side: ringed || art                       // the big thing on the left, words beside it

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * hero.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    Item {
        visible: !!hero.item
        anchors.fill: parent; anchors.margins: 16 * hero.u
        clip: true          // a list row opening into this card reveals it as it grows
        // name
        Row {
            spacing: 8 * hero.u
            LiveBadge { glyph: hero.item ? hero.item.glyph : ""; tint: hero.item ? hero.item.tint : "white"; s: 30; u: hero.u }
            T { anchors.verticalCenter: parent.verticalCenter; width: 260 * hero.u; text: hero.item ? hero.item.title : ""; font.pixelSize: ST.T.xl * hero.u; font.weight: Font.DemiBold }
        }
        // the big thing
        Item {
            id: big
            y: (hero.side ? 46 : 40) * hero.u
            width: (hero.side ? 124 : 320) * hero.u; height: hero.side ? width : 52 * hero.u
            readonly property real ringW: 9 * hero.u
            // ring
            Shape {
                anchors.fill: parent; visible: hero.ringed; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeColor: QsSingletons.IslandTint.track; strokeWidth: big.ringW; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: big.width / 2; centerY: big.height / 2; radiusX: big.width / 2 - big.ringW; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                ShapePath { strokeColor: hero.item ? hero.item.tint : "white"; strokeWidth: big.ringW; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: big.width / 2; centerY: big.height / 2; radiusX: big.width / 2 - big.ringW; radiusY: radiusX; startAngle: -90
                                   sweepAngle: 360 * Math.max(0, Math.min(1, hero.item ? hero.item.progress : 0)) } }
            }
            // music: a tile in its colour with a note, the artwork over it when there is one
            Rectangle {
                anchors.fill: parent; visible: hero.art; radius: ST.R.card * hero.u
                gradient: Gradient { GradientStop { position: 0; color: Qt.lighter(hero.item ? hero.item.tint : "#51cf66", 1.05) }
                                     GradientStop { position: 1; color: Qt.darker(hero.item ? hero.item.tint : "#51cf66", 1.6) } }
                Text { anchors.centerIn: parent; text: "\u{f075a}"; font.family: ST.ICON_FONT; font.pixelSize: parent.width * 0.4; color: "#e6ffffff" }
            }
            ClippingRectangle {
                anchors.fill: parent; visible: hero.art && artImage.status === Image.Ready; radius: ST.R.card * hero.u; color: QsSingletons.IslandTint.well
                Image { id: artImage; anchors.fill: parent; source: hero.art && hero.item.art ? hero.item.art : ""
                        fillMode: Image.PreserveAspectCrop; asynchronous: true
                        sourceSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2)) }
            }
            T {
                objectName: "liveHeroBig"
                visible: !hero.art
                anchors.centerIn: parent; width: hero.ringed ? parent.width - 30 * hero.u : parent.width
                horizontalAlignment: hero.ringed ? Text.AlignHCenter : Text.AlignLeft
                text: hero.item ? hero.item.big : ""
                font.pixelSize: (hero.ringed ? ST.T.d1 : ST.T.d3) * hero.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                color: hero.item && hero.item.kind === "rec" ? ST.C.bad : ST.C.text
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: ST.T.xl * hero.u
            }
        }
        // the words and keys
        Column {
            x: hero.side ? big.width + 24 * hero.u : 0
            y: hero.side ? 58 * hero.u : big.y + big.height + 4 * hero.u
            width: parent.width - x; spacing: 6 * hero.u
            T { width: parent.width; visible: text !== ""; font.pixelSize: ST.T.xl * hero.u; font.weight: Font.DemiBold
                text: hero.item ? (hero.item.kind === "music" ? hero.item.big : L.endsLine(hero.item.endsAt) || hero.item.line) : "" }
            T { width: parent.width; visible: text !== ""; color: ST.C.textDim
                text: hero.item ? (hero.item.kind === "music" ? hero.item.line : (L.endsLine(hero.item.endsAt) ? hero.item.line : "")) : "" }
            // music: where the song is
            Item {
                visible: !!hero.item && hero.item.kind === "music" && hero.item.progress >= 0
                width: parent.width; height: 4 * hero.u
                Rectangle { anchors.fill: parent; radius: height / 2; color: QsSingletons.IslandTint.track }
                Rectangle { width: parent.width * (hero.item ? Math.max(0, hero.item.progress) : 0); height: parent.height; radius: height / 2; color: hero.item ? hero.item.tint : "white" }
            }
            Row {
                topPadding: (hero.side ? 12 : 6) * hero.u; spacing: 12 * hero.u
                Repeater {
                    model: hero.item ? hero.item.keys : []
                    NW.RaisedKey {
                        required property string modelData; required property int index
                        objectName: "liveHeroKey-" + modelData
                        size: (index === 0 ? 48 : 40) * hero.u
                        filled: index === 0
                        accent: hero.item && hero.item.kind === "rec" ? ST.C.bad : hero.accent
                        glyph: L.KEYS[modelData].glyph
                        Accessible.name: L.KEYS[modelData].name
                        onPressed: hero.action(modelData)
                    }
                }
            }
        }
    }
}
