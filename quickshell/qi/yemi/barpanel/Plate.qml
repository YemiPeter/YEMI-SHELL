// YEMI-Shell: the card a page of the controls panel is made of (docs/BAR.md), in the shell's look; `on`: in the accent's light.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    property bool on: false
    readonly property var lk: QsSingletons.Look
    radius: 20
    gradient: Gradient {
        GradientStop { position: 0; color: on ? lk.lit : lk.cardTop }
        GradientStop { position: 1; color: on ? lk.lit : lk.cardBottom }
    }
}
