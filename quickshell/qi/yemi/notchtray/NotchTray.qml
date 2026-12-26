// YEMI-Shell: the island's File tray (owner, 2026-12-25), in place of rosa's tray (page 6): rosa's tray in the
// island's one design, in three looks, all built, one shown (Flags.islandTrayLook; a Settings switch comes
// later): B "big" (default) the chosen file big with its keys and every file as a tile; A "shelf" a row of
// lifted file cards with pills; C "list" a file list, the chosen file's keys and a drop well. Every file keeps
// rosa's tap, drag, drop-on-folder and right-click menu (FileHit.qml); files dropped anywhere join the tray.
// Data and actions: rosa's ShelfState and its backend. Words and sums in notchtray.js.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import Quickshell
import qs.qi.services
import "../../island-shelf"
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchtray.js" as Y

Item {
    id: tray
    objectName: "notchTray"
    property real u: 1
    readonly property var wantSize: Y.size(u)
    readonly property string look: Y.normLook(QsSingletons.Flags.islandTrayLook)
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property var items: ShelfState.items || []
    property var selected: []
    property bool selectMode: false
    readonly property var current: Y.chosen(items, selected)
    readonly property var chosenItems: selected.length ? items.filter(i => selected.includes(i.path)) : (current ? [current] : [])
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    function preview(it) { return it ? (ShelfState.filePreviews[it.path] || it.preview || "") : "" }
    function choose(path, many) { selected = Y.choose(selected, path, many || selectMode) }
    function paths() { return chosenItems.map(i => i.path) }
    function act(action) {
        var p = paths()
        if (!p.length && action !== "clear") return
        ShelfState.send(action === "clear" ? { action: "clear" } : { action: action, paths: p })
        if (action === "remove") selected = []
    }
    function open(p) { var l = p || paths(); if (l.length) Quickshell.execDetached([Quickshell.shellDir + "/scripts/open-with.py"].concat(l)) }   // each in its own app (scripts/open-with.py)
    function look(p) { var l = p || paths(); if (l.length) QuickLookState.show(l, 0, "external") }
    function transform() { ShelfState.transformPaths = paths(); ShelfState.transformOperation = "compress"; ShelfState.closeRequested(); ShelfState.transformOpen = true }
    function showInFolder(path) { Quickshell.execDetached([Quickshell.shellDir + "/scripts/open-with.py", "--reveal", path]) }   // Files / Dolphin, the file selected
    function rename(it) { renameDialog.path = it.path; renameInput.text = it.name; renameDialog.open() }
    function removeOrClear() { if (selected.length) act("remove"); else ShelfState.send({ action: "clear" }) }

    Connections { target: ShelfState; function onItemsChanged() { tray.selected = tray.selected.filter(p => tray.items.some(i => i.path === p)) } }
    Component.onCompleted: ShelfState.send({ action: "list" })

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * tray.u; elide: Text.ElideMiddle }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * tray.u; elide: Text.ElideRight }
    // a round key with its word under it
    component Key: Item {
        id: key
        property string glyph; property string word; property bool filled: false; property bool on: true
        signal pressed()
        width: 44 * tray.u; height: 54 * tray.u
        opacity: on ? 1 : 0.35
        NW.RaisedKey { anchors.horizontalCenter: parent.horizontalCenter; size: 36 * tray.u; filled: key.filled; accent: tray.accent
                       glyph: key.glyph; active: key.on; onPressed: key.pressed() }
        Dim { y: 40 * tray.u; anchors.horizontalCenter: parent.horizontalCenter; text: key.word; font.pixelSize: ST.T.xs * tray.u }
    }
    // a raised pill with a glyph and a word
    component Pill: Rectangle {
        id: pill
        property string glyph; property string word; property bool lit: false; property bool on: true
        signal pressed()
        height: 28 * tray.u; width: row.implicitWidth + 22 * tray.u; radius: height / 2
        opacity: on ? 1 : 0.35
        color: lit ? tray.accent : (ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
        RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        Row { id: row; anchors.centerIn: parent; spacing: 5 * tray.u
            Text { text: pill.glyph; font.family: ST.ICON_FONT; font.pixelSize: 14 * tray.u; color: pill.lit ? ST.C.ink : "#adb5bd"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: pill.word; color: pill.lit ? ST.C.ink : ST.C.text; font.pixelSize: ST.T.md * tray.u; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: ph; enabled: pill.on; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: pill.on; onTapped: pill.pressed() }
    }
    // the dashed "drop files" spot
    component DropSpot: Rectangle {
        property string word: "Drop files"
        property real glyphSize: 24
        radius: 14 * tray.u; color: "transparent"; border.width: 1.5; border.color: "#4a4b52"
        Column { anchors.centerIn: parent; spacing: 4 * tray.u
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f0415}"; font.family: ST.ICON_FONT; font.pixelSize: parent.parent.glyphSize * tray.u; color: ST.C.textDim }
            Dim { anchors.horizontalCenter: parent.horizontalCenter; text: parent.parent.word; horizontalAlignment: Text.AlignHCenter } }
    }
    readonly property bool has: current !== null

    Loader {
        anchors.fill: parent
        sourceComponent: tray.look === "shelf" ? shelfLook : tray.look === "list" ? listLook : bigLook
    }

    // ── B: the chosen file big + every file (default) ─────────────
    Component { id: bigLook; Item {
        objectName: "trayLook-big"
        NW.LiftCard {
            objectName: "trayBig"
            u: tray.u; width: 300 * tray.u; height: parent.height
            FileThumb { visible: tray.has; item: tray.current; preview: tray.preview(tray.current); size: 116 * tray.u; accent: tray.accent
                        anchors.horizontalCenter: parent.horizontalCenter; y: 14 * tray.u }
            T { visible: tray.has; y: 140 * tray.u; x: 14 * tray.u; width: parent.width - 28 * tray.u; horizontalAlignment: Text.AlignHCenter
                text: tray.has ? tray.current.name : ""; font.pixelSize: ST.T.xl * tray.u; font.weight: Font.DemiBold }
            Dim { visible: tray.has; y: 162 * tray.u; x: 14 * tray.u; width: parent.width - 28 * tray.u; horizontalAlignment: Text.AlignHCenter
                  text: tray.selected.length > 1 ? tray.selected.length + " files picked" : Y.bigLine(tray.current) }
            Row { visible: tray.has; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * tray.u; spacing: 2 * tray.u
                Key { objectName: "trayOpen"; glyph: "\u{f0214}"; word: "Open"; filled: true; onPressed: tray.open() }
                Key { glyph: "\u{f0208}"; word: "Look"; onPressed: tray.look() }
                Key { glyph: "\u{f018f}"; word: "Copy"; onPressed: tray.act("copy") }
                Key { glyph: "\u{f0497}"; word: "Share"; on: !!ShelfState.capabilities.share; onPressed: tray.act("share") }
                Key { glyph: "\u{f05c4}"; word: "ZIP"; onPressed: tray.act("archive") }
                Key { glyph: "\u{f0a7a}"; word: "Remove"; onPressed: tray.act("remove") } }
            DropSpot { visible: !tray.has; anchors.fill: parent; anchors.margins: 14 * tray.u; word: "Drop files here"; glyphSize: 32 }
        }
        NW.LiftCard {
            objectName: "trayAll"
            u: tray.u; x: 310 * tray.u; width: parent.width - x; height: parent.height
            Dim { x: 14 * tray.u; y: 12 * tray.u; text: Y.summary(tray.items); font.pixelSize: ST.T.md * tray.u }
            Row { anchors.right: parent.right; anchors.rightMargin: 12 * tray.u; y: 6 * tray.u; spacing: 6 * tray.u
                Pill { glyph: "\u{f0135}"; word: "Select"; lit: tray.selectMode; height: 24 * tray.u; onPressed: tray.selectMode = !tray.selectMode }
                Pill { glyph: "\u{f0a7a}"; word: tray.selected.length ? "Remove" : "Clear"; height: 24 * tray.u; on: tray.items.length > 0; onPressed: tray.removeOrClear() } }
            GridView {
                id: grid
                objectName: "trayGrid"
                x: 10 * tray.u; y: 38 * tray.u; width: parent.width - 20 * tray.u; height: parent.height - y - 10 * tray.u
                clip: true; boundsBehavior: Flickable.StopAtBounds
                cellWidth: width / 4; cellHeight: 108 * tray.u
                model: tray.items.concat([{ drop: true }])
                delegate: Item {
                    required property var modelData
                    width: grid.cellWidth; height: grid.cellHeight
                    readonly property bool picked: !modelData.drop && (tray.selected.includes(modelData.path) || (!tray.selected.length && tray.current && tray.current.path === modelData.path))
                    Rectangle {
                        visible: !modelData.drop
                        anchors.fill: parent; anchors.margins: 4 * tray.u; radius: 14 * tray.u
                        color: hitB.dropping ? "#26ffd60a" : parent.picked ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.well
                        border.width: parent.picked ? 2 : 0; border.color: tray.accent
                        FileThumb { item: modelData; preview: tray.preview(modelData); size: 46 * tray.u; accent: tray.accent
                                    anchors.horizontalCenter: parent.horizontalCenter; y: 10 * tray.u }
                        T { y: 62 * tray.u; x: 6 * tray.u; width: parent.width - 12 * tray.u; horizontalAlignment: Text.AlignHCenter
                            text: modelData.name || ""; font.pixelSize: ST.T.sm * tray.u }
                        Dim { y: 78 * tray.u; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Y.sizeLine(modelData); font.pixelSize: ST.T.xs * tray.u }
                        FileHit { id: hitB; item: modelData; host: tray; thumbnail: tray.preview(modelData) }
                    }
                    DropSpot { visible: !!modelData.drop; anchors.fill: parent; anchors.margins: 4 * tray.u; word: "Drop" }
                }
            }
        }
    } }

    // ── A: a shelf of file cards ──────────────────────────────────
    Component { id: shelfLook; Item {
        objectName: "trayLook-shelf"
        ListView {
            id: shelf
            objectName: "trayShelf"
            width: parent.width; height: 196 * tray.u
            orientation: ListView.Horizontal; spacing: 10 * tray.u
            clip: true; boundsBehavior: Flickable.StopAtBounds
            model: tray.items.concat([{ drop: true }])
            delegate: Item {
                required property var modelData
                width: (modelData.drop ? 86 : 112) * tray.u; height: 190 * tray.u
                readonly property bool picked: !modelData.drop && (tray.selected.includes(modelData.path) || (!tray.selected.length && tray.current && tray.current.path === modelData.path))
                NW.LiftCard {
                    anchors.fill: parent; u: tray.u
                    Rectangle { visible: parent.parent.picked || hitA.dropping; anchors.fill: parent; radius: ST.R.card * tray.u; color: hitA.dropping ? "#26ffd60a" : "transparent"; border.width: 2; border.color: tray.accent }
                    FileThumb { visible: !modelData.drop; item: modelData; preview: tray.preview(modelData); size: 72 * tray.u; accent: tray.accent
                                anchors.horizontalCenter: parent.horizontalCenter; y: 16 * tray.u }
                    T { visible: !modelData.drop; y: 104 * tray.u; x: 8 * tray.u; width: parent.width - 16 * tray.u; horizontalAlignment: Text.AlignHCenter
                        text: modelData.name || ""; font.weight: Font.DemiBold }
                    Dim { visible: !modelData.drop; y: 122 * tray.u; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Y.sizeLine(modelData) }
                    Dim { visible: !modelData.drop; y: 138 * tray.u; width: parent.width; horizontalAlignment: Text.AlignHCenter; text: Y.detail(modelData); color: ST.C.textFaint }
                    DropSpot { visible: !!modelData.drop; anchors.fill: parent; anchors.margins: 10 * tray.u }
                    FileHit { id: hitA; visible: !modelData.drop; item: modelData; host: tray; thumbnail: tray.preview(modelData) }
                }
            }
            WheelHandler { onWheel: e => { var d = Math.abs(e.angleDelta.x) > Math.abs(e.angleDelta.y) ? e.angleDelta.x : e.angleDelta.y
                shelf.contentX = Math.max(0, Math.min(shelf.contentWidth - shelf.width, shelf.contentX - d)) } }
        }
        Row {
            anchors.bottom: parent.bottom; spacing: 8 * tray.u
            Pill { objectName: "trayOpen"; glyph: "\u{f0214}"; word: "Open"; lit: true; on: tray.has; onPressed: tray.open() }
            Pill { glyph: "\u{f018f}"; word: "Copy"; on: tray.has; onPressed: tray.act("copy") }
            Pill { glyph: "\u{f0497}"; word: "Share"; on: tray.has && !!ShelfState.capabilities.share; onPressed: tray.act("share") }
            Pill { glyph: "\u{f05c4}"; word: "ZIP"; on: tray.has; onPressed: tray.act("archive") }
            Pill { glyph: "\u{f0403}"; word: tray.current && tray.current.pinned ? "Unpin" : "Pin"; on: tray.has; onPressed: tray.act("pin") }
        }
        Row {
            anchors.bottom: parent.bottom; anchors.right: parent.right; spacing: 8 * tray.u
            Pill { glyph: "\u{f0135}"; word: "Select"; lit: tray.selectMode; onPressed: tray.selectMode = !tray.selectMode }
            Pill { glyph: "\u{f0a7a}"; word: tray.selected.length ? "Remove" : "Clear"; on: tray.items.length > 0; onPressed: tray.removeOrClear() }
        }
    } }

    // ── C: a file list + the chosen file's keys + a drop well ─────
    Component { id: listLook; Item {
        objectName: "trayLook-list"
        NW.LiftCard {
            u: tray.u; width: 520 * tray.u; height: parent.height
            ListView {
                id: list
                objectName: "trayList"
                anchors.fill: parent; anchors.margins: 10 * tray.u
                clip: true; boundsBehavior: Flickable.StopAtBounds; spacing: 2 * tray.u
                model: tray.items
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool picked: tray.selected.includes(modelData.path) || (!tray.selected.length && tray.current && tray.current.path === modelData.path)
                    width: list.width; height: 37 * tray.u; radius: ST.R.well * tray.u
                    color: hitC.dropping ? "#26ffd60a" : picked ? QsSingletons.IslandTint.pillHover : "transparent"
                    FileThumb { item: modelData; preview: tray.preview(modelData); size: 28 * tray.u; accent: tray.accent; x: 6 * tray.u; anchors.verticalCenter: parent.verticalCenter }
                    T { x: 44 * tray.u; width: 250 * tray.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.weight: Font.DemiBold }
                    Dim { x: 304 * tray.u; width: 100 * tray.u; anchors.verticalCenter: parent.verticalCenter; text: Y.detail(modelData) }
                    Dim { anchors.right: parent.right; anchors.rightMargin: 34 * tray.u; anchors.verticalCenter: parent.verticalCenter; text: Y.sizeLine(modelData) }
                    Text { anchors.right: parent.right; anchors.rightMargin: 10 * tray.u; anchors.verticalCenter: parent.verticalCenter
                           text: "\u{f0403}"; font.family: ST.ICON_FONT; font.pixelSize: 14 * tray.u; color: modelData.pinned ? tray.accent : "#3a3b40" }
                    FileHit { id: hitC; item: modelData; host: tray; thumbnail: tray.preview(modelData) }
                }
                Dim { anchors.centerIn: parent; visible: list.count === 0; text: "No files yet: drop some here"; font.pixelSize: ST.T.lg * tray.u }
            }
        }
        NW.LiftCard {
            u: tray.u; x: 530 * tray.u; width: parent.width - x; height: (parent.height - 10 * tray.u) / 2
            T { x: 14 * tray.u; y: 10 * tray.u; width: parent.width - 28 * tray.u; text: tray.selected.length > 1 ? tray.selected.length + " files picked" : (tray.has ? tray.current.name : "Nothing picked") }
            Row { x: 10 * tray.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * tray.u; spacing: 6 * tray.u
                Key { objectName: "trayOpen"; glyph: "\u{f0214}"; word: "Open"; filled: true; on: tray.has; onPressed: tray.open() }
                Key { glyph: "\u{f018f}"; word: "Copy"; on: tray.has; onPressed: tray.act("copy") }
                Key { glyph: "\u{f0497}"; word: "Share"; on: tray.has && !!ShelfState.capabilities.share; onPressed: tray.act("share") }
                Key { glyph: "\u{f0a7a}"; word: "Remove"; on: tray.has; onPressed: tray.act("remove") } }
        }
        NW.LiftCard {
            u: tray.u; x: 530 * tray.u; y: (parent.height + 10 * tray.u) / 2; width: parent.width - x; height: (parent.height - 10 * tray.u) / 2
            Rectangle { anchors.fill: parent; anchors.margins: 10 * tray.u; radius: ST.R.well * tray.u; color: QsSingletons.IslandTint.well; border.width: 1.5; border.color: "#4a4b52"
                Column { anchors.centerIn: parent; spacing: 3 * tray.u
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f0552}"; font.family: ST.ICON_FONT; font.pixelSize: 26 * tray.u; color: ST.C.textDim }
                    Dim { anchors.horizontalCenter: parent.horizontalCenter; text: "Drop files here"; font.pixelSize: ST.T.md * tray.u }
                    Dim { anchors.horizontalCenter: parent.horizontalCenter; text: Y.summary(tray.items) + "  ·  " + Y.sizeText(Y.totalSize(tray.items)); color: ST.C.textFaint } } }
        }
    } }

    // rosa's notice line (an action's result or error), over the bottom edge for a few seconds
    Rectangle {
        visible: !!ShelfState.notice
        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: -16 * tray.u
        height: 22 * tray.u; width: noticeText.implicitWidth + 20 * tray.u; radius: height / 2
        color: QsSingletons.IslandTint.pill
        Text { id: noticeText; anchors.centerIn: parent; text: ShelfState.notice; color: ShelfState.noticeError ? "#ffb4aa" : ST.C.text; font.pixelSize: ST.T.sm * tray.u }
    }

    Popup {
        id: renameDialog
        property string path: ""
        anchors.centerIn: parent; width: Math.min(tray.width, 330); padding: 16; modal: false
        onOpened: ShelfState.interaction(true)
        onClosed: ShelfState.interaction(false)
        background: Rectangle { radius: ST.R.card; color: "#ee242426"; border.color: "#26ffffff" }
        contentItem: Column {
            spacing: 12
            Text { text: I18n.tr("Rename"); color: "white"; font.pixelSize: ST.T.xl; font.weight: Font.DemiBold }
            TextField { id: renameInput; width: 298; selectByMouse: true; color: "white"; background: Rectangle { radius: 10; color: "#25ffffff" }
                        onAccepted: renameConfirm.pressed() }
            Pill { id: renameConfirm; anchors.right: parent.right; glyph: "\u{f0e1e}"; word: "Rename"; lit: true
                   onPressed: { ShelfState.send({ action: "rename", paths: [renameDialog.path], name: renameInput.text }); renameDialog.close() } }
        }
    }

    DropArea { z: -1; anchors.fill: parent; keys: ["text/uri-list"]; onDropped: drop => { ShelfState.add(drop.urls); drop.acceptProposedAction() } }
}
