// YEMI-Shell: the shell's one card (owner, 2026-12-26: one look for everything): the island's lifted card
// (qi/yemi/notchwidgets/LiftCard.qml: lit from the top, a soft shadow, rounded corners), in Look's colours. Use it
// for any card on the island, in Settings, and later on the bar and desktop; a new material changes Look, not this.
import QtQuick
import "../singletons" as QsSingletons
import "../qi/yemi/notchwidgets" as NW

NW.LiftCard {
    u: 1
    radius: QsSingletons.Look.radius.card * u
    topColor: QsSingletons.Look.cardTop
    bottomColor: QsSingletons.Look.cardBottom
}
