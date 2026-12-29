// YEMI-Shell: the two keys side by side under a card's picture (docs/BAR.md): search, and the list to tidy up. While it searches the
// picture on the first one turns.
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P

Row {
    id: k
    property bool moving: true
    property real t: 0
    property bool searching: false
    property bool stops: false                // a second press ends the search
    property string second: ""
    property string secondIcon: "list"
    property bool secondOn: false
    signal search()
    signal other()
    spacing: P.LIST.gap
    component Half: Tap {
        id: h
        property string icon: ""
        property string word: ""
        property bool lit: false
        property real turn: 0
        width: k.second === "" ? P.INNER : (P.INNER - P.LIST.gap) / 2; height: 40; moving: k.moving; label: word; checked: lit
        Rectangle { anchors.fill: parent; radius: 20; color: h.lit ? QsSingletons.Look.accent : h.hovered ? Qt.lighter(QsSingletons.Look.lit, 1.15) : QsSingletons.Look.lit }
        Row { anchors.centerIn: parent; spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; name: h.icon; size: 16; line: 2.2; color: name.color; rotation: h.turn }
            Word { id: name; anchors.verticalCenter: parent.verticalCenter; text: h.word; size: 13; color: h.lit ? QsSingletons.Look.accentInk : QsSingletons.Look.text } }
    }
    Half { objectName: "searchKey"; icon: "search"; word: !k.searching ? "Search" : k.stops ? "Searching, stop" : "Searching…"; turn: k.searching && k.moving ? 14 * Math.sin(k.t * 6) : 0; onTapped: if (!k.searching || k.stops) k.search() }
    Half { objectName: "listKey"; visible: k.second !== ""; icon: k.secondIcon; word: k.second; lit: k.secondOn; onTapped: k.other() }
}
