// YEMI-Shell: the island's music card, Droppy style (owner's pick, 2026-12-23; frames in
// docs/island-reference/phase2/droppy-music/). Opened from the floating icon bar (Music).
// Resting: cover, title with a lyrics key, artist, bars; elapsed, the line, remaining; star, previous,
// play, next, output. The output key adds the speakers under the controls, inside the card. The lyrics
// key squeezes the card (title cut, star and output hidden) and opens a see-through panel on the right:
// one big line in the middle, the ones around it fading, expand and close at the top right.
// Not taken from the reference (owner): the player badge on the cover, the camera.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.qi.services
import qs.qi.rosa.services
import "../../island-shelf"
import "notchmusic.js" as NM

Item {
    id: root
    objectName: "notchMusic"
    property bool shown: true
    property real u: 1
    property bool outputsOpen: false
    property bool lyricsOpen: false
    signal fullLyricsRequested()
    function p(x) { return Math.round(x * u) }

    readonly property var outputList: NM.outputs(Pipewire.nodes.values, Pipewire.defaultAudioSink)
    readonly property var wantSize: NM.size(u, outputsOpen, lyricsOpen, outputList.length)
    onShownChanged: if (!shown) { outputsOpen = false; lyricsOpen = false }
    onLyricsOpenChanged: if (lyricsOpen) outputsOpen = false

    PwObjectTracker { objects: root.outputsOpen ? root.outputList : [] }

    // ---- the player ---------------------------------------------------------------------------------
    readonly property bool playing: MprisState.isPlaying
    readonly property string title: MprisState.trackTitle
    readonly property string artist: MprisState.trackArtist
    property var rejectedArt: []
    readonly property string art: [MprisState.expandedArtUrl, MprisState.expandedFallbackArtUrl, MprisState.applicationArtUrl]
        .find(url => url && !rejectedArt.includes(url)) || ""
    onTitleChanged: rejectedArt = []
    ShelfArtworkTint { id: tint; source: root.art }
    readonly property color accent: tint.found ? Qt.lighter(tint.color, 1.35) : "#9ab8ff"

    property bool positionHeld: false
    readonly property bool watching: shown && visible && !!QsWindow.window && QsWindow.window.visible
    onWatchingChanged: syncWatch()
    function syncWatch() { if (positionHeld !== watching) { positionHeld = watching; MprisState.watchPosition(positionHeld) } }
    property bool lyricsHeld: false
    readonly property bool lyricsWatching: watching && lyricsOpen
    onLyricsWatchingChanged: if (lyricsHeld !== lyricsWatching) { lyricsHeld = lyricsWatching; LyricsState.watch(lyricsHeld) }
    Component.onCompleted: syncWatch()
    Component.onDestruction: { if (positionHeld) MprisState.watchPosition(false); if (lyricsHeld) LyricsState.watch(false) }

    // ---- favourites (the star): our own list; players have no common "like" ---------------------
    property var favourites: []
    readonly property string favKey: NM.favKey(title, artist)
    readonly property bool starred: NM.isFav(favourites, favKey)
    FileView {
        id: favFile
        path: Quickshell.env("HOME") + "/.local/state/yemi-shell/music-favourites.json"
        atomicWrites: true
        printErrors: false
        onLoaded: { try { root.favourites = JSON.parse(text()).favourites || [] } catch (e) { root.favourites = [] } }
    }
    function toggleStar() {
        if (!favKey) return
        favourites = NM.toggleFav(favourites, favKey)
        favFile.setText(JSON.stringify({ favourites: favourites }, null, 1))
    }

    readonly property int easeMs: SettingsPreferences.accessibility.reduceMotion ? 0 : 260

    // ---- the card -----------------------------------------------------------------------------------
    Item {
        id: card
        objectName: "notchMusicCard"
        anchors.left: parent.left; anchors.top: parent.top
        width: root.lyricsOpen ? root.p(NM.CARD_SQ) - root.p(14) : parent.width
        height: root.p(NM.CARD_H) + (root.outputsOpen ? outputs.height : 0)
        Behavior on width { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }

        // top: cover, title + lyrics key, artist, bars
        ClippingRectangle {
            id: cover
            objectName: "notchMusicCover"
            width: root.p(58); height: width; radius: root.p(13)
            color: "#1c1c1f"
            Image {
                id: coverArt
                anchors.fill: parent
                source: root.art
                sourceSize: Qt.size(160, 160)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; mipmap: true
                onStatusChanged: if (status === Image.Error && source != "") root.rejectedArt = root.rejectedArt.concat([String(source)])
            }
            ShelfIcon { anchors.centerIn: parent; visible: coverArt.status !== Image.Ready; size: root.p(24); icon: "notch/music.svg"; color: "#8e8e93" }
        }
        Column {
            anchors.left: cover.right; anchors.leftMargin: root.p(12)
            anchors.right: meter.visible ? meter.left : parent.right; anchors.rightMargin: root.p(8)
            anchors.verticalCenter: cover.verticalCenter
            spacing: root.p(3)
            Row {
                width: parent.width
                spacing: root.p(7)
                Text {
                    id: titleText
                    objectName: "notchMusicTitle"
                    width: Math.min(implicitWidth, parent.width - lyricsKey.width - parent.spacing)
                    text: root.title || "Nothing playing"
                    color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                    font.family: ShelfStyle.displayFamily; font.pixelSize: root.p(15); font.weight: Font.DemiBold
                }
                // the lyrics key: a small sheet with text lines (white when the lyrics are open)
                Rectangle {
                    id: lyricsKey
                    objectName: "notchMusicLyricsKey"
                    anchors.verticalCenter: titleText.verticalCenter
                    width: root.p(20); height: root.p(18); radius: root.p(5)
                    color: root.lyricsOpen ? "white" : keyHover.hovered ? "#3a3a3f" : "#2a2a2e"
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Column {
                        anchors.centerIn: parent
                        spacing: root.p(2)
                        Repeater {
                            model: [1, 0.72, 0.86]
                            Rectangle {
                                required property real modelData
                                width: root.p(11) * modelData; height: Math.max(1, root.p(1.6)); radius: height / 2
                                color: root.lyricsOpen ? "#1c1c1f" : "#e8e8ea"
                            }
                        }
                    }
                    HoverHandler { id: keyHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: root.lyricsOpen = !root.lyricsOpen }
                    Accessible.role: Accessible.Button; Accessible.name: "Lyrics"
                }
            }
            Text {
                objectName: "notchMusicArtist"
                width: parent.width
                text: root.artist || MprisState.identity || ""
                color: "#9a9aa0"; elide: Text.ElideRight; textFormat: Text.PlainText
                font.family: ShelfStyle.textFamily; font.pixelSize: root.p(13)
            }
        }
        ShelfAudioMeter {
            id: meter
            visible: !root.lyricsOpen
            anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: root.p(4)
            width: root.p(26); height: root.p(18)
            opacity: root.playing ? 0.85 : 0.3
            tint: root.accent
        }

        // middle: elapsed, the line, remaining
        Item {
            id: progress
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: cover.bottom; anchors.topMargin: root.p(14)
            height: root.p(16)
            Text {
                id: elapsed
                objectName: "notchMusicElapsed"
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: root.p(32)
                text: NM.timeText(seekBar.dragging ? seekBar.dragValue : MprisState.position)
                color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
            }
            // the line: album-coloured fill with a soft glow; grows and shows a knob under the cursor
            Item {
                id: seekBar
                objectName: "notchMusicSeek"
                anchors.left: elapsed.right; anchors.right: remaining.left
                anchors.leftMargin: root.p(4); anchors.rightMargin: root.p(6)
                anchors.verticalCenter: parent.verticalCenter
                height: root.p(16)
                readonly property real length: Math.max(0, MprisState.length)
                readonly property bool canSeek: MprisState.canSeek && length > 0
                property bool dragging: false
                property real dragValue: 0
                readonly property real fraction: length > 0 ? Math.max(0, Math.min(1, (dragging ? dragValue : MprisState.position) / length)) : 0
                readonly property bool lifted: seekHover.hovered || dragging
                property real trackH: lifted ? root.p(7) : root.p(4)
                Behavior on trackH { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                Rectangle {   // track
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width; height: seekBar.trackH; radius: height / 2
                    color: "#2e2e33"
                }
                Rectangle {   // glow under the fill
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(seekBar.trackH, parent.width * seekBar.fraction) + root.p(6)
                    x: -root.p(3)
                    height: seekBar.trackH + root.p(6); radius: height / 2
                    color: root.accent
                    opacity: root.playing ? 0.22 : 0.1
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                Rectangle {   // fill
                    id: fill
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(seekBar.trackH, parent.width * seekBar.fraction)
                    height: seekBar.trackH; radius: height / 2
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: root.accent }
                        GradientStop { position: 1; color: "white" }
                    }
                    // a small shine running along the played part while the song plays
                    Rectangle {
                        visible: root.playing && fill.width > root.p(30) && root.easeMs > 0
                        width: root.p(22); height: parent.height; radius: parent.radius
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0; color: "#00ffffff" }
                            GradientStop { position: 0.5; color: "#aaffffff" }
                            GradientStop { position: 1; color: "#00ffffff" }
                        }
                        NumberAnimation on x { from: -root.p(22); to: fill.width; duration: 2400; loops: Animation.Infinite; running: root.playing && root.watching }
                    }
                }
                Rectangle {   // knob
                    width: root.p(12); height: width; radius: width / 2
                    color: "white"
                    x: parent.width * seekBar.fraction - width / 2
                    anchors.verticalCenter: parent.verticalCenter
                    scale: seekBar.lifted && seekBar.canSeek ? 1 : 0
                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                }
                HoverHandler { id: seekHover; enabled: seekBar.canSeek; cursorShape: Qt.PointingHandCursor }
                MouseArea {
                    anchors.fill: parent
                    enabled: seekBar.canSeek
                    function valueAt(x) { return Math.max(0, Math.min(1, x / width)) * seekBar.length }
                    onPressed: mouse => { seekBar.dragValue = valueAt(mouse.x); seekBar.dragging = true; ShelfState.interaction(true) }
                    onPositionChanged: mouse => { if (pressed) seekBar.dragValue = valueAt(mouse.x) }
                    onReleased: { MprisState.seek(seekBar.dragValue); seekBar.dragging = false; ShelfState.interaction(false) }
                    onCanceled: { seekBar.dragging = false; ShelfState.interaction(false) }
                }
            }
            Text {
                id: remaining
                objectName: "notchMusicRemaining"
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                width: root.p(36); horizontalAlignment: Text.AlignRight
                text: NM.remainText(seekBar.dragging ? seekBar.dragValue : MprisState.position, MprisState.length)
                color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
            }
        }

        // bottom: star, previous / play / next, output (star and output hide beside the lyrics)
        Item {
            id: controls
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: progress.bottom; anchors.topMargin: root.p(10)
            height: root.p(44)
            ShelfButton {
                objectName: "notchMusicStar"
                visible: !root.lyricsOpen
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                implicitWidth: root.p(34); implicitHeight: root.p(34); flat: true
                accessibleLabel: root.starred ? "Remove from favourites" : "Add to favourites"
                enabled: !!root.favKey
                onClicked: root.toggleStar()
                Text {
                    anchors.centerIn: parent
                    text: root.starred ? "★" : "☆"
                    color: root.starred ? "white" : "#b5b5bb"
                    font.pixelSize: root.p(19)
                }
            }
            MediaTransport {
                anchors.centerIn: parent
                height: parent.height
                spacing: root.lyricsOpen ? root.p(6) : root.p(16)
                playing: root.playing
                buttonWidth: root.p(44)
            }
            ShelfButton {
                objectName: "notchMusicOutput"
                visible: !root.lyricsOpen
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                implicitWidth: root.p(34); implicitHeight: root.p(34); iconSize: root.p(17)
                radius: width / 2
                flat: !root.outputsOpen; selected: root.outputsOpen; selectedColor: "#3a3a3f"
                icon: "laptop.png"; foreground: "#e8e8ea"
                accessibleLabel: "Sound output"
                onClicked: root.outputsOpen = !root.outputsOpen
            }
        }

        // the speakers, under the controls, inside the card
        Column {
            id: outputs
            objectName: "notchMusicOutputs"
            anchors.top: controls.bottom; anchors.topMargin: root.p(6)
            width: parent.width
            visible: root.outputsOpen
            Repeater {
                model: root.outputsOpen ? root.outputList.slice(0, 4) : []
                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData === Pipewire.defaultAudioSink
                    objectName: "notchMusicOutputRow" + index
                    width: outputs.width; height: root.p(NM.OUTPUT_ROW)
                    Rectangle {
                        anchors.fill: parent; anchors.topMargin: root.p(3); anchors.bottomMargin: root.p(3)
                        radius: height / 2
                        color: rowHover.hovered ? "#2a2a2e" : "#1c1c1f"
                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: root.p(12); anchors.rightMargin: root.p(8)
                            spacing: root.p(9)
                            ShelfIcon {
                                size: root.p(15)
                                icon: /head|bluez|buds|airpod/i.test(modelData.name + " " + NM.sinkName(modelData)) ? "notch/headphones.svg" : "laptop.png"
                                color: "#d0d0d4"
                            }
                            Text {
                                Layout.fillWidth: true
                                text: NM.sinkName(modelData)
                                color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                                font.family: ShelfStyle.textFamily; font.pixelSize: root.p(12); font.weight: Font.DemiBold
                            }
                            Rectangle {   // the tick in a circle
                                visible: current
                                width: root.p(18); height: width; radius: width / 2
                                color: "white"
                                Text { anchors.centerIn: parent; text: "✓"; color: "#1c1c1f"; font.pixelSize: root.p(11); font.weight: Font.Bold }
                            }
                        }
                        HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: Pipewire.preferredDefaultAudioSink = modelData }
                    }
                }
            }
            Text {
                visible: root.outputsOpen && root.outputList.length === 0
                width: parent.width; height: root.p(NM.OUTPUT_ROW)
                verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                text: "No speakers found"; color: "#8e8e93"; font.pixelSize: root.p(12)
            }
        }
    }

    // ---- the lyrics, on the right ---------------------------------------------------------------------
    Rectangle {   // the divider
        visible: lyricsPanel.opacity > 0.01
        opacity: lyricsPanel.opacity
        x: card.width + root.p(6)
        anchors.verticalCenter: lyricsPanel.verticalCenter
        width: 1; height: lyricsPanel.height * 0.62
        color: "#33ffffff"
    }
    Rectangle {
        id: lyricsPanel
        objectName: "notchMusicLyrics"
        x: card.width + root.p(14)
        width: root.p(NM.LYRICS_W) - root.p(2)
        y: 0; height: root.p(NM.CARD_H)
        radius: root.p(18)
        color: "#cc26262a"
        border.width: 1; border.color: "#14ffffff"
        opacity: root.lyricsOpen ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: root.easeMs } }
        clip: true
        readonly property int line: NM.lyricIndex(LyricsState.lines, LyricsState.synced, MprisState.position)

        ListView {
            id: lyricLines
            anchors.fill: parent
            anchors.leftMargin: root.p(18); anchors.rightMargin: root.p(18)
            interactive: false
            model: root.lyricsOpen ? LyricsState.lines : []
            currentIndex: Math.max(0, lyricsPanel.line)
            highlightRangeMode: ListView.StrictlyEnforceRange
            preferredHighlightBegin: height / 2 - root.p(16)
            preferredHighlightEnd: height / 2 + root.p(16)
            highlightMoveDuration: root.easeMs * 1.4
            spacing: root.p(6)
            delegate: Text {
                required property var modelData
                required property int index
                readonly property bool now: index === Math.max(0, lyricsPanel.line)
                width: lyricLines.width
                text: modelData.text
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight
                textFormat: Text.PlainText
                color: "white"
                opacity: NM.lineOpacity(index, lyricsPanel.line)
                font.family: ShelfStyle.displayFamily
                font.pixelSize: now ? root.p(17) : root.p(14)
                font.weight: now ? Font.Bold : Font.DemiBold
                Behavior on opacity { NumberAnimation { duration: 220 } }
                TapHandler { enabled: LyricsState.synced && MprisState.canSeek; onTapped: MprisState.seek(modelData.t) }
            }
        }
        Text {
            anchors.centerIn: parent
            visible: !LyricsState.lines.length
            text: LyricsState.status === "loading" ? "Finding lyrics…" : "No lyrics for this song"
            color: "#9a9aa0"; font.pixelSize: root.p(14); font.family: ShelfStyle.textFamily; font.weight: Font.DemiBold
        }
        Row {
            anchors.top: parent.top; anchors.right: parent.right; anchors.margins: root.p(9)
            spacing: root.p(6)
            ShelfButton {
                objectName: "notchMusicLyricsExpand"
                implicitWidth: root.p(22); implicitHeight: root.p(22); iconSize: root.p(11); radius: width / 2
                icon: "notch/maximize-2.svg"; foreground: "#d0d0d4"
                accessibleLabel: "All lyrics"
                onClicked: root.fullLyricsRequested()
            }
            ShelfButton {
                objectName: "notchMusicLyricsClose"
                implicitWidth: root.p(22); implicitHeight: root.p(22); iconSize: root.p(11); radius: width / 2
                icon: "notch/x.svg"; foreground: "#d0d0d4"
                accessibleLabel: "Close lyrics"
                onClicked: root.lyricsOpen = false
            }
        }
    }
}
