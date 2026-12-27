// YEMI-Shell: one design on a strip of desktop (IslandDesignsCard.qml). It draws the design once, keeps a still picture and
// lets the design go, so a page of them costs nothing; while `moving` the real one runs, animations and all.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    id: dp
    property string kind: ""
    property string look: ""
    property bool notch: false
    property bool moving: false
    property int pad: 6
    property bool cropped: false             // fill the width and cut the bottom off (a tall card in a thin strip)
    readonly property var lk: QsSingletons.Look
    property var shot: null                  // the still picture (an ItemGrabResult; kept, or its url dies)
    readonly property bool live: sample.active
    readonly property real natW: sample.item ? sample.item.implicitWidth : still.implicitWidth / 2
    readonly property real natH: sample.item ? sample.item.implicitHeight : still.implicitHeight / 2
    readonly property bool hangs: notch && kind !== "notif"      // a notch hangs from the strip's top edge
    readonly property real fit: cropped && natW > 0 ? Math.min(1, (width - 2 * pad) / natW) : natW > 0 ? Math.min(1, (width - 2 * pad) / natW, (height - (hangs ? pad : 2 * pad)) / natH) : 1
    // anything that changes the picture takes a new one
    readonly property string sort: kind + look + notch + lk.stage + lk.accent + lk.cardTop
    onSortChanged: shot = null
    clip: true
    radius: 10
    gradient: Gradient { orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.darker(dp.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(dp.lk.accent, 3.6) } }

    Item {
        anchors.horizontalCenter: parent.horizontalCenter
        y: dp.hangs ? 0 : dp.cropped && height > dp.height - 2 * dp.pad ? dp.pad : (dp.height - height) / 2
        width: dp.natW * dp.fit; height: dp.natH * dp.fit
        Image { id: still; anchors.fill: parent; visible: !sample.active; source: dp.shot ? dp.shot.url : ""; smooth: true; mipmap: true; cache: false }
        Loader { id: sample; objectName: "sample"; active: dp.moving || !dp.shot; scale: dp.fit; transformOrigin: Item.TopLeft
            sourceComponent: Component { FaceSample { kind: dp.kind; look: dp.look; notch: dp.notch; width: implicitWidth; height: implicitHeight } } }
    }
    Timer { interval: 350; repeat: true; running: !dp.shot && !!sample.item && dp.visible
            onTriggered: { const was = dp.sort; sample.item.grabToImage(r => { if (dp.sort === was) dp.shot = r }, Qt.size(sample.item.width * 2, sample.item.height * 2)) } }
}
