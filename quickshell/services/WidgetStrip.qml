pragma Singleton
// YEMI-Shell: the island's widget strip (owner, 2026-12-24: Toppnotch's card layout). Holds the cards
// on the strip (Flags.islandWidgets, in order) and whether it is being edited or a card is being added.
// The strip (qi/yemi/notchwidgets/WidgetStrip.qml) draws the cards; its own tab row under the island
// (rosa's notchNav, patch rosawidgetstrip in qi/tools/qi-yemi.py) has Edit and Add. Logic in
// qi/yemi/notchwidgets/notchwidgets.js.
import QtQuick
import Quickshell
import "../singletons" as QsSingletons
import "../qi/yemi/notchwidgets/notchwidgets.js" as W

Singleton {
    id: root
    readonly property var cards: W.normalize(QsSingletons.Flags.islandWidgets)
    readonly property var addable: W.available(cards)
    property bool editing: false
    property bool adding: false
    // what the strip shows ({list, addCard, width}); the island takes `width` (notchhome.js viewSize)
    readonly property var layout: W.layout(cards, editing, adding)

    function save(list) { QsSingletons.Flags.islandWidgets = list }
    function remove(key) { save(W.remove(cards, key)) }
    function add(key) { save(W.add(cards, key)); if (W.available(W.add(cards, key)).length === 0) adding = false }
    function move(from, to) { save(W.move(cards, from, to)) }
    function toggleEdit() { adding = false; editing = !editing }
    function toggleAdd() { editing = false; adding = !adding }
    function done() { editing = false; adding = false }
}
