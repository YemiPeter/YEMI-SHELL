// YEMI-Shell: one lifted card in the island's single design (the Widget Strip design, owner 2026-12-24;
// docs/ISLAND-TODO.md): a rectangle with rounded corners, lit from the top (lighter top, darker bottom),
// a faint glow along its top edge and a soft shadow all round it, a little deeper below. Put it behind a
// card's content; `u` is the island's scale.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "notchwidgets.js" as W
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Item {
    id: card
    property real u: 1
    property real radius: ST.R.card * u
    property color topColor: QsSingletons.IslandTint.cardTop
    property color bottomColor: QsSingletons.IslandTint.cardBottom
    property color shade: ST.C.shadow
    property bool lifted: false        // dragged or pressed: a deeper shadow

    RectangularShadow {
        anchors.fill: parent
        radius: card.radius
        offset.y: (card.lifted ? ST.SHADOW.lifted.y : ST.SHADOW.card.y) * card.u
        blur: (card.lifted ? ST.SHADOW.lifted.blur : ST.SHADOW.card.blur) * card.u
        spread: 1
        color: card.shade
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: card.height
                GradientStop { position: 0; color: card.topColor }
                GradientStop { position: 1; color: card.bottomColor }
            }
            PathSvg { path: W.squircle(card.width, card.height, card.radius) }
        }
        ShapePath {
            fillColor: "transparent"
            strokeWidth: 1
            strokeGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: card.height
                GradientStop { position: 0; color: "#12ffffff" }
                GradientStop { position: 0.5; color: "#05ffffff" }
                GradientStop { position: 1; color: "#00ffffff" }
            }
            PathSvg { path: W.squircle(card.width, card.height, card.radius) }
        }
    }
}
