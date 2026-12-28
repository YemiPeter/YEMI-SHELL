// YEMI-Shell: a line of text in the controls panel, in the shell's look (docs/BAR.md).
import QtQuick
import "../../../singletons" as QsSingletons

Text {
    property real size: 14
    property bool strong: true
    color: strong ? QsSingletons.Look.text : QsSingletons.Look.textSoft
    font.family: QsSingletons.Look.font
    font.pixelSize: size
    font.weight: strong ? Font.DemiBold : Font.Normal
    font.features: ({ "tnum": 1 })            // numbers keep their width while they change
    elide: Text.ElideRight
    textFormat: Text.PlainText
}
