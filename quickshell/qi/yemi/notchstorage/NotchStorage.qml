// YEMI-Shell: the island's Storage page (owner, 2026-12-25), in place of rosa's (page 14, StorageShelf): a disk
// card (used, free of total, rosa's dotted bar, warm when nearly full), the biggest folders (measured with du,
// read only; a tap opens the folder), and three tiles for rosa's tools: Clean up (review caches and logs, then
// move the chosen ones to Trash), Previews (clear the generated preview cache) and Apps (list, uninstall after a
// confirm). Data and actions: rosa's ShelfState and its backend. Words and sums in notchstorage.js.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchstorage.js" as D

Item {
    id: store
    objectName: "notchStorage"
    property real u: 1
    readonly property var wantSize: D.size(u)
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property var disk: ShelfState.storageInfo
    readonly property string home: Quickshell.env("HOME")
    property var folderSizes: ({})
    readonly property var folders: D.folderRows(folderSizes, home)
    readonly property bool cleanupOpen: cleanup.opened     // (for tests)
    readonly property bool appsOpen: apps.opened
    function closePanels() { cleanup.close(); apps.close() }
    readonly property color levelColor: ({ good: accent, warn: ST.C.warn, bad: ST.C.bad })[D.level(disk.used, disk.total)]
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    function refresh() { ShelfState.send({ action: "storage" }); du.running = false; du.running = true }
    Component.onCompleted: refresh()
    onVisibleChanged: if (visible) refresh()
    Process {
        id: du
        command: ["du", "-sb"].concat(D.folderPaths(store.home))
        stdout: StdioCollector { onStreamFinished: store.folderSizes = D.parseDu(this.text) }
    }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * store.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * store.u }
    component Pill: Rectangle {
        id: pill
        property string glyph; property string word; property bool lit: false; property bool on: true
        signal pressed()
        height: 26 * store.u; width: row.implicitWidth + 20 * store.u; radius: height / 2
        opacity: on ? 1 : 0.35
        color: lit ? store.accent : (ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
        RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        Row { id: row; anchors.centerIn: parent; spacing: 5 * store.u
            Text { visible: !!pill.glyph; text: pill.glyph; font.family: ST.ICON_FONT; font.pixelSize: 13 * store.u; color: pill.lit ? ST.C.ink : "#adb5bd"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: pill.word; color: pill.lit ? ST.C.ink : ST.C.text; font.pixelSize: ST.T.md * store.u; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: ph; enabled: pill.on; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: pill.on; onTapped: pill.pressed() }
    }

    // ── the disk ──────────────────────────────────────────────────
    NW.LiftCard {
        objectName: "storageDisk"
        u: store.u; width: 300 * store.u; height: parent.height
        Item { x: 14 * store.u; y: 12 * store.u; width: parent.width - 28 * store.u; height: parent.height - 24 * store.u
            Row { spacing: 6 * store.u
                Text { text: "\u{f02ca}"; font.family: ST.ICON_FONT; font.pixelSize: 15 * store.u; color: store.accent; anchors.verticalCenter: parent.verticalCenter }
                Dim { text: "Disk  ·  home"; anchors.verticalCenter: parent.verticalCenter } }
            NW.RaisedKey { anchors.right: parent.right; size: 26 * store.u; filled: false; glyph: "\u{f0450}"; onPressed: store.refresh() }
            T { objectName: "storageUsed"; y: 34 * store.u; text: store.disk.total > 0 ? D.bytes(store.disk.used) + " used" : "Measuring…"
                font.pixelSize: ST.T.d2 * store.u; font.weight: Font.DemiBold }
            Dim { y: 74 * store.u; text: store.disk.total > 0 ? D.freeLine(store.disk.free, store.disk.total) : ""; font.pixelSize: ST.T.md * store.u }
            // rosa's dotted bar: 64 × 6 dots, lit for the used space
            Rectangle {
                y: 104 * store.u; width: parent.width; height: 62 * store.u; radius: ST.R.well * store.u; color: QsSingletons.IslandTint.well
                Grid {
                    id: dots
                    anchors.fill: parent; anchors.margins: 8 * store.u
                    columns: 64; rowSpacing: 4 * store.u; columnSpacing: 1.6 * store.u
                    readonly property int lit: D.litDots(store.disk.used, store.disk.total)
                    Repeater {
                        model: D.DOTS
                        Rectangle { required property int index
                            width: (dots.width - 63 * dots.columnSpacing) / 64; height: 4 * store.u; radius: 1
                            color: index < dots.lit ? store.levelColor : "#34353b" }
                    }
                }
            }
            T { anchors.bottom: parent.bottom; text: D.percent(store.disk.used, store.disk.total) + "% full"; color: store.levelColor; font.weight: Font.DemiBold }
            Dim { anchors.bottom: parent.bottom; anchors.right: parent.right; text: D.level(store.disk.used, store.disk.total) === "good" ? "Plenty of room" : "Getting full: clean up below" }
        }
    }

    // ── the biggest folders ───────────────────────────────────────
    NW.LiftCard {
        objectName: "storageFolders"
        u: store.u; x: 310 * store.u; width: 230 * store.u; height: parent.height
        Item { x: 12 * store.u; y: 12 * store.u; width: parent.width - 24 * store.u; height: parent.height - 24 * store.u
            Dim { text: "Biggest folders" }
            Column {
                y: 20 * store.u; width: parent.width; spacing: 1 * store.u   // seven rows fit
                Repeater {
                    model: store.folders
                    Item {
                        required property var modelData
                        width: parent.width; height: 29 * store.u
                        Text { anchors.verticalCenter: parent.verticalCenter; text: modelData.glyph; font.family: ST.ICON_FONT; font.pixelSize: 15 * store.u; color: "#adb5bd" }
                        T { x: 24 * store.u; y: 2 * store.u; text: modelData.name }
                        T { anchors.right: parent.right; y: 2 * store.u; text: D.bytes(modelData.size); color: ST.C.textDim }
                        Rectangle { x: 24 * store.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 3 * store.u; width: parent.width - 24 * store.u; height: 3 * store.u; radius: height / 2; color: QsSingletons.IslandTint.track
                            Rectangle { width: Math.max(height, parent.width * modelData.part); height: parent.height; radius: parent.radius; color: store.accent } }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Quickshell.execDetached([Quickshell.shellDir + "/scripts/open-with.py", modelData.path]) }
                    }
                }
            }
            Dim { anchors.centerIn: parent; visible: store.folders.length === 0; text: du.running ? "Measuring folders…" : "No folders measured" }
        }
    }

    // ── rosa's tools as three tiles ───────────────────────────────
    component Tile: NW.LiftCard {
        id: tile
        property string glyph; property string title; property string big; property string action; property bool on: true
        signal pressed()
        u: store.u; x: 550 * store.u; width: parent.width - x; height: (parent.height - 20 * store.u) / 3
        Row { x: 12 * store.u; y: 10 * store.u; spacing: 6 * store.u
            Text { text: tile.glyph; font.family: ST.ICON_FONT; font.pixelSize: 14 * store.u; color: store.accent; anchors.verticalCenter: parent.verticalCenter }
            Dim { text: tile.title; anchors.verticalCenter: parent.verticalCenter } }
        T { x: 12 * store.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * store.u; width: parent.width - 100 * store.u; text: tile.big; font.pixelSize: ST.T.lg * store.u; font.weight: Font.DemiBold }
        Pill { anchors.right: parent.right; anchors.rightMargin: 10 * store.u; anchors.verticalCenter: parent.verticalCenter; word: tile.action; on: tile.on; onPressed: tile.pressed() }
    }
    Tile { objectName: "storageCleanup"; y: 0; glyph: "\u{f00e2}"; title: "Clean up"; big: "Caches and logs"; action: "Review"
           onPressed: { cleanup.selection = []; ShelfState.reviewCleanup(); cleanup.open() } }
    Tile { objectName: "storagePreviews"; y: parent.height / 3 + 3 * store.u; glyph: "\u{f02e9}"; title: "Previews"; big: D.bytes(store.disk.cache); action: "Clear"
           on: store.disk.cache > 0; onPressed: ShelfState.send({ action: "cleanPreviews" }) }
    Tile { objectName: "storageApps"; y: 2 * parent.height / 3 + 6 * store.u; glyph: "\u{f003b}"; title: "Apps"; big: ShelfState.appBusy ? "Removing…" : "Your apps"; action: "Manage"
           onPressed: { ShelfState.send({ action: "applications" }); apps.app = null; apps.open() } }

    // ── Clean up: rosa's review, then Move to Trash ───────────────
    component Panel: Popup {
        anchors.centerIn: parent; width: Math.min(store.width, 460 * store.u); height: Math.min(store.height + 20 * store.u, 300 * store.u)
        padding: 14 * store.u; modal: false
        onOpened: ShelfState.interaction(true)
        onClosed: ShelfState.interaction(false)
        background: Rectangle { radius: ST.R.card * store.u; color: "#f2232428"; border.color: "#26ffffff"
            RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 8; blur: 24; color: ST.C.shadow } }
    }
    Panel {
        id: cleanup
        objectName: "storageCleanupPanel"
        property var selection: []
        Connections { target: ShelfState; function onCleanupReviewChanged() { cleanup.selection = (ShelfState.cleanupReview.items || []).map(r => r.path) } }
        contentItem: Item {
            T { text: "Clean up"; font.pixelSize: ST.T.xl * store.u; font.weight: Font.DemiBold }
            Dim { y: 22 * store.u; width: parent.width; text: "Only caches, logs and build outputs. The ones you keep ticked go to Trash."; wrapMode: Text.Wrap }
            ListView {
                id: items
                y: 54 * store.u; width: parent.width; height: parent.height - y - 40 * store.u
                clip: true; spacing: 4 * store.u; boundsBehavior: Flickable.StopAtBounds
                model: ShelfState.cleanupReview.items || []
                delegate: Rectangle {
                    required property var modelData
                    readonly property bool picked: cleanup.selection.includes(modelData.path)
                    width: items.width; height: 32 * store.u; radius: ST.R.well * store.u; color: picked ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.well
                    Text { x: 8 * store.u; anchors.verticalCenter: parent.verticalCenter; text: parent.picked ? "\u{f0132}" : "\u{f0131}"
                           font.family: ST.ICON_FONT; font.pixelSize: 16 * store.u; color: parent.picked ? store.accent : ST.C.textDim }
                    T { x: 30 * store.u; width: parent.width - 110 * store.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.path; elide: Text.ElideLeft; font.pixelSize: ST.T.sm * store.u }
                    Dim { anchors.right: parent.right; anchors.rightMargin: 8 * store.u; anchors.verticalCenter: parent.verticalCenter; text: D.bytes(modelData.size) }
                    TapHandler { onTapped: cleanup.selection = parent.picked ? cleanup.selection.filter(p => p !== modelData.path) : cleanup.selection.concat([modelData.path]) }
                }
                Dim { anchors.centerIn: parent; visible: items.count === 0; text: ShelfState.cleanupBusy ? "Looking for files…" : (ShelfState.cleanupError || "Nothing to clean") }
            }
            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; spacing: 8 * store.u
                Pill { word: "Done"; onPressed: cleanup.close() }
                Pill { glyph: "\u{f0a7a}"; word: "Move to Trash"; lit: true; on: !ShelfState.cleanupBusy && cleanup.selection.length > 0
                       onPressed: ShelfState.applyCleanup(cleanup.selection) }
            }
        }
    }

    // ── Apps: rosa's list and uninstall, after a confirm ──────────
    Panel {
        id: apps
        objectName: "storageAppsPanel"
        property var app: null           // the app being confirmed
        contentItem: Item {
            T { text: apps.app ? "Uninstall " + apps.app.name + "?" : "Your apps"; width: parent.width; font.pixelSize: ST.T.xl * store.u; font.weight: Font.DemiBold }
            ListView {
                id: appList
                visible: !apps.app
                y: 30 * store.u; width: parent.width; height: parent.height - y - 36 * store.u
                clip: true; spacing: 4 * store.u; boundsBehavior: Flickable.StopAtBounds
                model: ShelfState.installedApps
                delegate: Rectangle {
                    required property var modelData
                    width: appList.width; height: 38 * store.u; radius: ST.R.well * store.u; color: QsSingletons.IslandTint.well
                    Image { x: 8 * store.u; anchors.verticalCenter: parent.verticalCenter; width: 22 * store.u; height: width
                            source: IconResolver.forAppId(modelData.icon || modelData.id); sourceSize: Qt.size(44, 44); asynchronous: true }
                    T { x: 38 * store.u; width: parent.width - 150 * store.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.name }
                    Dim { anchors.right: parent.right; anchors.rightMargin: 44 * store.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.size || modelData.kind || "" }
                    NW.RaisedKey { anchors.right: parent.right; anchors.rightMargin: 8 * store.u; anchors.verticalCenter: parent.verticalCenter; size: 26 * store.u; filled: false
                                   glyph: "\u{f0a7a}"; active: !!modelData.removable && !ShelfState.appBusy; opacity: active ? 1 : 0.3
                                   onPressed: { apps.app = modelData; ShelfState.appDataReview = ({}) } }
                }
                Dim { anchors.centerIn: parent; visible: appList.count === 0; text: "No apps you installed yourself" }
            }
            Dim {
                visible: !!apps.app
                y: 34 * store.u; width: parent.width; wrapMode: Text.Wrap; font.pixelSize: ST.T.md * store.u
                text: apps.app && apps.app.kind === "flatpak" ? "The app will be removed. Its personal data is kept." : "The app's launcher and AppImage will be moved to Trash."
            }
            Row {
                anchors.right: parent.right; anchors.bottom: parent.bottom; spacing: 8 * store.u
                Pill { word: apps.app ? "Cancel" : "Done"; onPressed: apps.app ? apps.app = null : apps.close() }
                Pill { visible: !!apps.app; glyph: "\u{f0a7a}"; word: "Uninstall"; lit: true
                       onPressed: { ShelfState.send({ action: "uninstall", id: apps.app.id, confirmed: true, removeData: false }); apps.app = null } }
            }
        }
    }
}
