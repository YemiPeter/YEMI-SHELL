// YEMI-Shell: a File tray file's picture (owner, 2026-12-25): a photo or a video with a thumbnail shows it in a
// rounded square; anything else gets a glossy badge in its kind's colour with a white glyph, lit from the top
// like the Extensions icons. A small accent pin sits on pinned files.
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "notchtray.js" as Y
import "../../../singletons" as QsSingletons

Item {
    id: thumb
    property var item: null
    property string preview: ""          // a thumbnail path from rosa's backend, if any
    property real size: 64
    property color accent: "white"
    readonly property string k: Y.kind(item)
    readonly property bool picture: preview !== "" && (k === "photo" || k === "video")
    readonly property real r: size * 0.22

    width: size; height: size
    RectangularShadow { anchors.fill: parent; radius: thumb.r; offset.y: Math.max(1, thumb.size * 0.05); blur: thumb.size * 0.16; color: ST.C.shadowSoft }
    Rectangle {
        anchors.fill: parent; radius: thumb.r
        visible: !thumb.picture
        border.width: 1; border.color: "#33ffffff"
        gradient: Gradient {
            GradientStop { position: 0; color: Y.tint(thumb.k)[0] }
            GradientStop { position: 1; color: Y.tint(thumb.k)[1] }
        }
        Rectangle {   // the glossy top half
            x: 2; y: 2; width: parent.width - 4; height: parent.height * 0.46; radius: thumb.r - 2
            gradient: Gradient { GradientStop { position: 0; color: "#4dffffff" } GradientStop { position: 1; color: "#00ffffff" } }
        }
        Text {
            anchors.centerIn: parent
            text: Y.glyph(thumb.k)
            color: Y.glyphInk(thumb.k)
            font.family: ST.ICON_FONT; font.pixelSize: thumb.size * 0.5
        }
    }
    ClippingRectangle {
        anchors.fill: parent; radius: thumb.r
        visible: thumb.picture
        color: QsSingletons.IslandTint.well
        Image {
            anchors.fill: parent
            source: thumb.picture ? thumb.preview : ""
            sourceSize: Qt.size(thumb.size * 2, thumb.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true; mipmap: true
        }
        Text {   // a video plays from here: a small play mark
            visible: thumb.k === "video"
            anchors.centerIn: parent
            text: "\u{f040a}"; color: "white"; style: Text.Raised; styleColor: "#80000000"
            font.family: ST.ICON_FONT; font.pixelSize: thumb.size * 0.36
        }
    }
    Rectangle {
        visible: !!(thumb.item && thumb.item.pinned)
        width: Math.max(16, thumb.size * 0.3); height: width; radius: width / 2
        x: thumb.size - width * 0.7; y: thumb.size - width * 0.7
        color: thumb.accent
        Text { anchors.centerIn: parent; text: "\u{f0403}"; color: ST.C.ink; font.family: ST.ICON_FONT; font.pixelSize: parent.width * 0.62 }
    }
}
