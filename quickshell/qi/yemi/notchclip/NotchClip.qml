// YEMI-Shell: the island's Clipboard page (owner, 2026-12-25), in place of rosa's clipboard (page 7). Filters
// (all, favourites, colours, links, pictures, code, text) and a search on top; under them one of two looks,
// chosen by Flags.islandClipLook (a switch button later; "board" the default):
//   "board" layout C: your pinned clips on a wide card, the rest as a board of small tiles
//   "row"   layout A: a sliding row of lifted cards
// A tap copies a clip (it says "Copied" for a moment); pin, favourite and remove are on each clip; Clear all
// (tap twice) empties the whole history. Clips and
// actions are rosa's (ShelfState.clips, island-shelf/backend.py). Logic in notchclip.js.
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchclip.js" as X

Item {
    id: root
    objectName: "notchClip"
    property real u: 1
    readonly property var wantSize: X.size(u)
    property string lookOverride: ""   // tests
    readonly property string look: X.look(lookOverride || QsSingletons.Flags.islandClipLook)
    readonly property color accent: QsSingletons.Theme.vermLit
    property var clips: ShelfState.clips          // tests hand in their own
    property string category: "all"
    property string query: ""
    readonly property var shown: X.filter(clips, category, query)
    property double now: Date.now()
    property string copiedPath: ""
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    function copy(item) { if (!item) return; ShelfState.send({ action: "copyClip", path: item.path }); copiedPath = item.path; copiedOff.restart() }
    function pin(item) { ShelfState.send({ action: "pinClip", path: item.path }) }
    function favourite(item) { ShelfState.send({ action: "favoriteClip", path: item.path }) }
    function remove(item) { ShelfState.send({ action: "removeClip", path: item.path }) }
    // Clear all (owner, 2026-12-25: "a general clear button that clears everything"): every clip in the history,
    // pinned ones too, whatever the filter. It deletes them for good, so the first tap only arms it: the pill
    // asks "Tap again to clear" for a few seconds, and a second tap clears.
    property bool clearArmed: false
    Timer { id: disarm; interval: X.CLEAR_ARM_MS; onTriggered: root.clearArmed = false }
    function clearAll() {
        if (!clearArmed) { clearArmed = true; disarm.restart(); return }
        clearArmed = false; disarm.stop()
        var paths = X.allPaths(clips)
        for (var i = 0; i < paths.length; i++) ShelfState.send({ action: "removeClip", path: paths[i] })
    }
    Timer { id: copiedOff; interval: X.COPIED_MS; onTriggered: root.copiedPath = "" }
    Timer { interval: 30000; repeat: true; running: root.visible; onTriggered: root.now = Date.now() }
    onVisibleChanged: if (visible) { now = Date.now(); ShelfState.send({ action: "clipboard" }) }
    Component.onCompleted: ShelfState.send({ action: "clipboard" })

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * root.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    // ── filters and search ────────────────────────────────────────
    Row {
        id: filters
        height: X.HEAD_H * root.u; spacing: 8 * root.u
        Repeater {
            model: X.FILTERS
            Rectangle {
                id: f
                required property var modelData
                readonly property bool here: root.category === modelData.key
                objectName: "clipFilter-" + modelData.key
                height: X.HEAD_H * root.u; radius: height / 2
                width: (modelData.glyph ? 34 : lbl.implicitWidth + 24) * root.u
                color: here ? root.accent : (fh.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
                RectangularShadow { anchors.fill: parent; z: -1; radius: f.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
                Text { anchors.centerIn: parent; visible: !!f.modelData.glyph; text: f.modelData.glyph; font.family: ST.ICON_FONT
                       font.pixelSize: 15 * root.u; color: f.here ? ST.C.ink : "#adb5bd" }
                T { id: lbl; anchors.centerIn: parent; visible: !f.modelData.glyph; text: f.modelData.label; font.weight: Font.DemiBold; color: f.here ? ST.C.ink : ST.C.text }
                HoverHandler { id: fh; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.category = f.modelData.key }
                Accessible.role: Accessible.Button; Accessible.name: modelData.label
            }
        }
    }
    Rectangle {
        id: clearPill
        objectName: "clipClearAll"
        visible: root.clips.length > 0
        anchors.right: searchBox.left; anchors.rightMargin: 8 * root.u
        height: X.HEAD_H * root.u; radius: height / 2
        width: clearText.implicitWidth + 24 * root.u
        color: root.clearArmed ? ST.C.bad : (ch.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
        Behavior on width { NumberAnimation { duration: 140 } }
        RectangularShadow { anchors.fill: parent; z: -1; radius: clearPill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        T { id: clearText; anchors.centerIn: parent; text: root.clearArmed ? "Tap again to clear" : "Clear all"; font.weight: Font.DemiBold
            color: root.clearArmed ? "white" : ST.C.text }
        HoverHandler { id: ch; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.clearAll() }
        Accessible.role: Accessible.Button; Accessible.name: root.clearArmed ? "Tap again to clear the whole clipboard history" : "Clear all"
    }
    Rectangle {
        id: searchBox
        anchors.right: parent.right
        width: 180 * root.u; height: X.HEAD_H * root.u; radius: height / 2; color: QsSingletons.IslandTint.well
        Text { x: 9 * root.u; anchors.verticalCenter: parent.verticalCenter; text: "\u{f0349}"; font.family: ST.ICON_FONT; font.pixelSize: 14 * root.u; color: ST.C.textFaint }
        TextField {
            id: search
            objectName: "clipSearch"
            anchors.left: parent.left; anchors.right: parent.right; anchors.leftMargin: 28 * root.u; anchors.rightMargin: 8 * root.u
            anchors.verticalCenter: parent.verticalCenter
            background: null; color: ST.C.text; font.pixelSize: ST.T.md * root.u
            placeholderText: "Search"; placeholderTextColor: ST.C.textFaint
            onTextChanged: root.query = text
            onActiveFocusChanged: ShelfState.interaction(activeFocus)
        }
    }

    // ── the look ──────────────────────────────────────────────────
    Item {
        id: body
        y: (X.HEAD_H + X.GAP) * root.u; width: parent.width; height: parent.height - y
        ClipBoard {
            anchors.fill: parent
            visible: root.look === "board"
            page: root
        }
        ClipRow {
            anchors.fill: parent
            visible: root.look === "row"
            page: root
        }
        // nothing to show
        Column {
            anchors.centerIn: parent; spacing: 6 * root.u
            visible: root.shown.length === 0
            Text { anchors.horizontalCenter: parent.horizontalCenter; text: "\u{f014c}"; font.family: ST.ICON_FONT; font.pixelSize: 30 * root.u; color: ST.C.textFaint }
            T { anchors.horizontalCenter: parent.horizontalCenter; text: root.query || root.category !== "all" ? "Nothing matches" : "Nothing copied yet"
                font.pixelSize: ST.T.xl * root.u; font.weight: Font.DemiBold }
            T { anchors.horizontalCenter: parent.horizontalCenter; color: ST.C.textDim; text: root.query || root.category !== "all" ? "Try another filter or word" : "What you copy shows up here" }
        }
    }
}
