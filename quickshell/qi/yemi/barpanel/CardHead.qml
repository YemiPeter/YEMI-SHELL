// YEMI-Shell: the top of a card in the controls panel (docs/BAR.md): back to the controls, the card's name, and the switch of
// the thing itself where it has one.
import QtQuick
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "barpanel.js" as P

Item {
    id: h
    property string title: ""
    property bool switches: false
    property bool on: false
    property bool moving: true
    signal back()
    signal switched(bool on)
    width: P.INNER; height: 38
    Tap { objectName: "cardBack"; width: 38; height: 38; moving: h.moving; label: "Back to the controls"; onTapped: h.back()
          Plate { anchors.fill: parent; radius: 19; Icon { anchors.centerIn: parent; anchors.horizontalCenterOffset: -1; name: "back"; size: 16; line: 2.4; color: QsSingletons.Look.text } } }
    Word { objectName: "cardTitle"; x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 110; text: h.title; size: 17 }
    Look.Toggle { objectName: "cardSwitch"; visible: h.switches; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; checked: h.on; Accessible.name: h.title; onToggled: on => h.switched(on)
                  off: QsSingletons.Look.groove; knob: h.on ? QsSingletons.Look.accentInk : QsSingletons.Look.textDim }
}
