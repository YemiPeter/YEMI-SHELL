// YEMI-Shell: what one clip looks like inside a tile or card (the Clipboard page, both looks): a colour as a
// swatch with its code, a picture, a link as its site and path, code with colours, or the text itself.
// `big`: a card (more lines, larger type); otherwise a small board tile.
import QtQuick
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "notchclip.js" as X
import "../../../singletons" as QsSingletons

Item {
    id: face
    property var item: null
    property bool big: false
    property real u: 1
    readonly property string kind: X.kind(item)
    readonly property string value: item ? String(item.text || "").trim() : ""
    readonly property real r: ST.R.well * u

    // colour
    Rectangle {
        visible: face.kind === "color"
        anchors.fill: parent; radius: face.r
        color: face.kind === "color" ? face.value : "transparent"
        border.width: 1; border.color: "#26ffffff"
        Text { anchors.centerIn: parent; text: face.value.toUpperCase(); color: X.ink(face.value)
               font.pixelSize: (face.big ? ST.T.d1 : ST.T.xl) * face.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
    }
    // picture
    ClippingRectangle {
        visible: face.kind === "image"
        anchors.fill: parent; radius: face.r; color: QsSingletons.IslandTint.well
        Image { anchors.fill: parent; source: face.kind === "image" && face.item ? face.item.image : ""
                fillMode: face.big ? Image.PreserveAspectFit : Image.PreserveAspectCrop; asynchronous: true
                sourceSize: Qt.size(Math.max(1, width * 2), Math.max(1, height * 2)) }
    }
    // link
    Column {
        visible: face.kind === "link"
        anchors.centerIn: parent; width: parent.width - 8 * face.u; spacing: 3 * face.u
        Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f0337}"; font.family: ST.ICON_FONT
               font.pixelSize: (face.big ? 26 : 18) * face.u; color: "#74c0fc" }
        Text { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: X.host(face.value); color: ST.C.text
               font.pixelSize: (face.big ? ST.T.xl : ST.T.lg) * face.u; font.weight: Font.DemiBold; elide: Text.ElideRight; textFormat: Text.PlainText }
        Text { width: parent.width; visible: face.big || face.height > 60 * face.u; horizontalAlignment: Text.AlignHCenter
               text: X.linkPath(face.value); color: ST.C.textDim; font.pixelSize: ST.T.sm * face.u; elide: Text.ElideMiddle; textFormat: Text.PlainText }
    }
    // code
    Rectangle {
        visible: face.kind === "code"
        anchors.fill: parent; radius: face.r; color: QsSingletons.IslandTint.well; clip: true
        Text { anchors.fill: parent; anchors.margins: 8 * face.u; textFormat: Text.StyledText; text: face.kind === "code" ? X.highlight(face.value) : ""
               font.family: "monospace"; font.pixelSize: (face.big ? ST.T.md : ST.T.sm) * face.u; color: ST.C.text; wrapMode: Text.Wrap }
    }
    // text
    Text {
        visible: face.kind === "text"
        anchors.fill: parent
        text: face.value; textFormat: Text.PlainText
        color: ST.C.text; wrapMode: Text.Wrap; elide: Text.ElideRight
        maximumLineCount: face.big ? 7 : 3
        font.pixelSize: (face.big ? ST.T.lg : ST.T.md) * face.u
    }
}
