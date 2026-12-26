// YEMI-Shell: a screenshot just taken, on the island (owner, 2026-12-26), in place of rosa's ShotCard: one lifted
// card with the picture (tap opens it, drag it out into any app), "Screenshot" and where it went, and keys:
// Edit (satty, or swappy), Copy (the picture to the clipboard), Folder. Every key closes the card.
import QtQuick
import Quickshell
import Quickshell.Widgets
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchnotif" as NN
import "../../../singletons" as QsSingletons
import "notchevents.js" as E

Item {
    id: shot
    objectName: "shotPop"
    property color tint: "white"
    property string path: ""
    readonly property Item hero: thumb
    readonly property real wantH: 84
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property string url: path ? "file://" + path : ""
    readonly property string folder: path.slice(0, path.lastIndexOf("/"))
    signal dismissed()
    property var run: (cmd) => Quickshell.execDetached(cmd)   // tests swap this

    function edit() { shot.run(E.editCommand(shot.path)); shot.dismissed(); }
    function copy() { shot.run(["sh", "-c", "wl-copy --type image/png < \"$1\"", "sh", shot.path]); shot.dismissed(); }
    function openFolder() { shot.run([Quickshell.shellDir + "/scripts/open-with.py", shot.folder]); shot.dismissed(); }

    NW.LiftCard { anchors.fill: parent }
    ClippingRectangle {
        id: thumb
        objectName: "shotThumb"
        x: 10; anchors.verticalCenter: parent.verticalCenter
        width: 104; height: parent.height - 20; radius: 12; color: QsSingletons.IslandTint.well
        Image { anchors.fill: parent; source: shot.url; sourceSize: Qt.size(208, 128); fillMode: Image.PreserveAspectCrop; asynchronous: true }
        Drag.active: drag.active
        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: ({ "text/uri-list": shot.url })
        DragHandler { id: drag; target: null }
        TapHandler { onTapped: { shot.run([Quickshell.shellDir + "/scripts/open-with.py", shot.path]); shot.dismissed() } }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    Column {
        anchors.verticalCenter: parent.verticalCenter
        x: thumb.x + thumb.width + 14; width: parent.width - x - keys.width - 12
        spacing: 3
        Text { width: parent.width; text: "Screenshot"; color: ST.C.text; font.pixelSize: ST.T.xl; font.weight: Font.DemiBold; elide: Text.ElideRight }
        Text { objectName: "shotWhere"; width: parent.width; text: E.shotWhere(shot.folder); color: ST.C.textDim; font.pixelSize: ST.T.sm; elide: Text.ElideRight }
    }
    Row {
        id: keys
        anchors.right: parent.right; anchors.rightMargin: 12; anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        NN.NotifPill { objectName: "shotEdit"; accent: shot.accent; text: "Edit"; onPressed: shot.edit() }
        NN.NotifPill { objectName: "shotCopy"; accent: shot.accent; lit: true; text: "Copy"; onPressed: shot.copy() }
        NN.NotifPill { objectName: "shotFolder"; accent: shot.accent; text: "Folder"; onPressed: shot.openFolder() }
    }
}
