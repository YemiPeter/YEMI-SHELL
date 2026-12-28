// YEMI-Shell: one choice of a few in the controls panel (docs/BAR.md): a round key with its name, or, with an `icon`, a square one
// with the icon above. The chosen one is in the accent (or `tone`).
import QtQuick
import "../../../singletons" as QsSingletons

Tap {
    id: k
    property string name: ""
    property string icon: ""
    property color tone: lk.accent
    property color ink: lk.accentInk
    readonly property var lk: QsSingletons.Look
    readonly property color words: checked ? ink : lk.text
    label: name
    height: icon ? 72 : 38
    corner: icon ? 20 : 19
    Plate { anchors.fill: parent; radius: k.corner; on: k.hovered }
    Rectangle { anchors.fill: parent; radius: k.corner; color: k.tone; opacity: k.checked ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 200 } } }
    Icon { visible: k.icon !== ""; name: k.icon || "wifi"; size: 20; x: (k.width - 20) / 2; y: 15; color: k.words }
    Word { width: parent.width - 16; x: 8; y: k.icon ? 43 : (k.height - height) / 2; horizontalAlignment: Text.AlignHCenter; text: k.name; size: k.icon ? 12 : 13; color: k.words }
}
