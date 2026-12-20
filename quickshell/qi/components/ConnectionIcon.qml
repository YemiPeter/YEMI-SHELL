// From Quickintosh (GPL-3.0-or-later), components/ConnectionIcon.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import qs.qi.services

Image {
    id: symbol
    required property string icon
    required property int size
    property color color: ConnectionIconContrast.activeInk
    width: size
    height: size
    source: icon ? (Quickshell.shellDir + "/qi") + "/assets/icons/yemi/" + (icon.startsWith("wifi/") ? icon : "connections/" + icon.split("/").pop()).replace(/\.(png|svg)$/, "") + ".svg" /* YEMI-Shell: Lucide glyphs, not SF Symbols renders */ : ""
    fillMode: Image.PreserveAspectFit
    smooth: true
    mipmap: true
    layer.enabled: true
    layer.smooth: true
    layer.mipmap: true
    layer.textureSize: Qt.size(width * 4, height * 4)
    layer.effect: ShaderEffect {
        property var source
        property color tint: symbol.color
        fragmentShader: (Quickshell.shellDir + "/qi") + "/components/bar-tint.frag.qsb"
    }
}
