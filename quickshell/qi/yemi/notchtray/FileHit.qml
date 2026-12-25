// YEMI-Shell: what a File tray file does under the pointer, the same in every look (rosa's file tray kept):
// a click picks it (Ctrl or select mode adds it), a double click opens it, a drag carries the picked files out,
// files dropped on a folder go into it, and a right click opens rosa's menu (Quick Look, Transform, ZIP,
// Unzip, Rename, Pin, Track folder, Copy, Share, Show in folder, Remove). Put it over a file's card or row.
import QtQuick
import Quickshell
import qs.qi.file_drag
import qs.qi.services
import "../../island-shelf"

Item {
    id: hit
    required property var item
    required property var host            // the NotchTray: selected, choose(), act(), open(), look(), rename()
    property string thumbnail: ""
    readonly property bool dropping: folderDrop.containsDrag
    anchors.fill: parent

    MouseArea {
        id: mouse
        objectName: "trayFile-" + (hit.item ? hit.item.name : "")
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        drag.target: dragProxy; drag.threshold: 8
        onPressed: e => {
            if (e.button === Qt.RightButton) { if (!hit.host.selected.includes(hit.item.path)) hit.host.selected = [hit.item.path] }
            else hit.host.choose(hit.item.path, !!(e.modifiers & Qt.ControlModifier))
        }
        onClicked: e => { if (e.button === Qt.RightButton) fileMenu.toggleAt(mouse, e.x, e.y) }
        onDoubleClicked: hit.host.open([hit.item.path])
    }
    SafeFileDrag {
        id: dragProxy
        width: 1; height: 1
        active: mouse.drag.active
        supportedActions: Qt.CopyAction; proposedAction: Qt.CopyAction
        mimeData: ({ "text/uri-list": hit.host.chosenItems.map(i => i.uri).join("\r\n") + "\r\n" })
        imageSource: hit.thumbnail; imageSourceSize: Qt.size(80, 80); hotSpot: Qt.point(40, 40)
        onFinished: { x = 0; y = 0 }
    }
    DropArea {
        id: folderDrop
        anchors.fill: parent
        enabled: !!(hit.item && hit.item.directory)
        keys: ["text/uri-list"]
        onDropped: drop => {
            const paths = Array.from(drop.urls).map(String)
            ShelfState.add(drop.urls)
            ShelfState.send({ action: "folder", paths: paths, target: hit.item.path })
            drop.acceptProposedAction()
        }
    }
    ShelfMenu {
        id: fileMenu
        ShelfMenuItem { symbol: "notch/eye.svg"; text: I18n.tr("Quick Look"); onTriggered: hit.host.look([hit.item.path]) }
        ShelfMenuItem { symbol: "notch/refresh-cw.svg"; text: I18n.tr("Transform…"); onTriggered: hit.host.transform() }
        ShelfMenuItem { symbol: "notch/package.svg"; text: I18n.tr("Create ZIP"); onTriggered: hit.host.act("archive") }
        ShelfMenuItem { visible: String(hit.item.name).toLowerCase().endsWith(".zip"); height: visible ? implicitHeight : 0
                        symbol: "notch/package.svg"; text: I18n.tr("Unzip"); onTriggered: hit.host.act("unzip") }
        ShelfMenuItem { symbol: "notch/edit-3.svg"; text: I18n.tr("Rename…"); onTriggered: hit.host.rename(hit.item) }
        ShelfMenuSeparator {}
        ShelfMenuItem { symbol: "notch/check.svg"; text: hit.item.pinned ? I18n.tr("Unpin") : I18n.tr("Pin"); onTriggered: hit.host.act("pin") }
        ShelfMenuItem { visible: !!hit.item.directory; height: visible ? implicitHeight : 0; symbol: "notch/eye.svg"
                        text: hit.item.tracked ? I18n.tr("Stop tracking folder") : I18n.tr("Track folder"); onTriggered: hit.host.act("track") }
        ShelfMenuItem { symbol: "notch/copy.svg"; text: I18n.tr("Copy"); onTriggered: hit.host.act("copy") }
        ShelfMenuItem { symbol: "notch/send.svg"; visible: !!ShelfState.capabilities.share; height: visible ? implicitHeight : 0
                        text: ShelfState.capabilities.kdeconnect ? I18n.tr("Share with KDE Connect") : I18n.tr("Share with LocalSend"); onTriggered: hit.host.act("share") }
        ShelfMenuItem { symbol: "notch/folder.svg"; text: I18n.tr("Show in folder"); onTriggered: hit.host.showInFolder(hit.item.path) }
        ShelfMenuItem { symbol: "notch/trash-2.svg"; text: I18n.tr("Remove from tray"); onTriggered: hit.host.act("remove") }
    }
}
