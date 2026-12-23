// YEMI-Shell: the island's music card, Droppy style (owner's pick, 2026-12-23; docs/ISLAND-DESIGN-REFS.md).
// Opened from the floating icon bar (Music). Reuses rosa's player parts (MprisState, MediaSeek,
// MediaTransport, ShelfAudioMeter, LyricsState) and lays them out like the reference: cover and title with
// the lyrics key, bars on the right; times either side of the line; star, previous, play, next, output.
// The output key lists the speakers under the card; the lyrics key opens a panel beside it.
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
    function p(x) { return Math.round(x * u) }

    readonly property var outputList: NM.outputs(Pipewire.nodes.values, Pipewire.defaultAudioSink)
    readonly property var wantSize: NM.size(u, outputsOpen, lyricsOpen, outputList.length)
    onShownChanged: if (!shown) { outputsOpen = false; lyricsOpen = false }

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

    // ---- layout -------------------------------------------------------------------------------------
    Row {
        spacing: root.p(12)
        anchors.horizontalCenter: parent.horizontalCenter

        Column {
            id: cardColumn
            width: root.p(NM.CARD_W)
            spacing: 0

            Item {
                id: card
                objectName: "notchMusicCard"
                width: parent.width
                height: root.p(NM.CARD_H)

                // top: cover, title + lyrics key, artist, bars
                ClippingRectangle {
                    id: cover
                    objectName: "notchMusicCover"
                    width: root.p(56); height: width; radius: root.p(12)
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
                    anchors.right: meter.left; anchors.rightMargin: root.p(8)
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
                        Rectangle {
                            id: lyricsKey
                            objectName: "notchMusicLyricsKey"
                            anchors.verticalCenter: titleText.verticalCenter
                            width: root.p(16); height: root.p(17); radius: root.p(4)
                            color: root.lyricsOpen ? "white" : "#d8d8dc"
                            Text { anchors.centerIn: parent; text: "L"; color: "#1c1c1f"; font.pixelSize: root.p(11); font.weight: Font.Bold; font.family: ShelfStyle.textFamily }
                            TapHandler { onTapped: root.lyricsOpen = !root.lyricsOpen }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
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
                    anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: root.p(4)
                    width: root.p(30); height: root.p(22)
                    opacity: root.playing ? 1 : 0.35
                    tint: tint.color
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
                        width: root.p(34)
                        text: NM.timeText(MprisState.position)
                        color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
                    }
                    MediaSeek {
                        compact: true
                        anchors.left: elapsed.right; anchors.right: remaining.left
                        anchors.leftMargin: root.p(4); anchors.rightMargin: root.p(4)
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text {
                        id: remaining
                        objectName: "notchMusicRemaining"
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        width: root.p(38); horizontalAlignment: Text.AlignRight
                        text: NM.remainText(MprisState.position, MprisState.length)
                        color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
                    }
                }

                // bottom: star, previous / play / next, output
                Item {
                    anchors.left: parent.left; anchors.right: parent.right
                    anchors.top: progress.bottom; anchors.topMargin: root.p(8)
                    anchors.bottom: parent.bottom
                    ShelfButton {
                        objectName: "notchMusicStar"
                        anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: root.p(34); implicitHeight: root.p(34); flat: true
                        Text {
                            anchors.centerIn: parent
                            text: root.starred ? "\u2605" : "\u2606"
                            color: root.starred ? "#ffcc00" : "#b5b5bb"
                            font.pixelSize: root.p(18)
                        }
                        accessibleLabel: root.starred ? "Remove from favourites" : "Add to favourites"
                        enabled: !!root.favKey
                        onClicked: root.toggleStar()
                    }
                    MediaTransport {
                        anchors.centerIn: parent
                        height: root.p(40)
                        spacing: root.p(14)
                        playing: root.playing
                        buttonWidth: root.p(40)
                    }
                    ShelfButton {
                        objectName: "notchMusicOutput"
                        anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                        implicitWidth: root.p(34); implicitHeight: root.p(34); iconSize: root.p(17)
                        flat: !root.outputsOpen; selected: root.outputsOpen; selectedColor: "#3affffff"
                        icon: "laptop.png"; foreground: "#e8e8ea"
                        accessibleLabel: "Sound output"
                        onClicked: root.outputsOpen = !root.outputsOpen
                    }
                }
            }

            // the speakers, under the card
            Column {
                objectName: "notchMusicOutputs"
                width: parent.width
                visible: root.outputsOpen
                Repeater {
                    model: root.outputsOpen ? root.outputList.slice(0, 4) : []
                    delegate: Item {
                        required property var modelData
                        required property int index
                        readonly property bool current: modelData === Pipewire.defaultAudioSink
                        objectName: "notchMusicOutputRow" + index
                        width: parent.width; height: root.p(NM.OUTPUT_ROW)
                        Rectangle {
                            anchors.fill: parent; anchors.topMargin: root.p(3); anchors.bottomMargin: root.p(3)
                            radius: height / 2
                            color: rowHover.hovered ? "#2a2a2e" : "#1c1c1f"
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: root.p(12); anchors.rightMargin: root.p(12)
                                spacing: root.p(9)
                                ShelfIcon {
                                    size: root.p(14)
                                    icon: /head|bluez|buds|airpod/i.test(modelData.name + " " + NM.sinkName(modelData)) ? "notch/headphones.svg" : "laptop.png"
                                    color: "#b5b5bb"
                                }
                                Text {
                                    Layout.fillWidth: true
                                    text: NM.sinkName(modelData)
                                    color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                                    font.family: ShelfStyle.textFamily; font.pixelSize: root.p(12); font.weight: Font.Medium
                                }
                                ShelfIcon { visible: current; size: root.p(14); icon: "notch/check.svg"; color: "white" }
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

        // the lyrics, beside the card
        Rectangle {
            id: lyricsPanel
            objectName: "notchMusicLyrics"
            visible: root.lyricsOpen
            width: root.p(NM.LYRICS_W) - parent.spacing
            height: root.p(NM.CARD_H)
            radius: root.p(16)
            color: "#161618"
            readonly property int line: NM.lyricIndex(LyricsState.lines, LyricsState.synced, MprisState.position)
            onLineChanged: if (line >= 0) lyricLines.positionViewAtIndex(line, ListView.Center)
            ListView {
                id: lyricLines
                anchors.fill: parent; anchors.margins: root.p(14); anchors.rightMargin: root.p(30)
                clip: true; spacing: root.p(8)
                model: root.lyricsOpen ? LyricsState.lines : []
                delegate: Text {
                    required property var modelData
                    required property int index
                    width: lyricLines.width
                    text: modelData.text
                    wrapMode: Text.WordWrap; textFormat: Text.PlainText
                    color: index === lyricsPanel.line ? "white" : "#5d5d63"
                    font.family: ShelfStyle.displayFamily; font.pixelSize: root.p(14); font.weight: Font.DemiBold
                    Behavior on color { ColorAnimation { duration: 200 } }
                    TapHandler { enabled: LyricsState.synced && MprisState.canSeek; onTapped: MprisState.seek(modelData.t) }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: !LyricsState.lines.length
                text: LyricsState.status === "loading" ? "Finding lyrics…" : "No lyrics for this song"
                color: "#8e8e93"; font.pixelSize: root.p(13); font.family: ShelfStyle.textFamily
            }
            ShelfButton {
                objectName: "notchMusicLyricsClose"
                anchors.top: parent.top; anchors.right: parent.right; anchors.margins: root.p(8)
                implicitWidth: root.p(22); implicitHeight: root.p(22); iconSize: root.p(11)
                icon: "notch/x.svg"; foreground: "#b5b5bb"
                accessibleLabel: "Close lyrics"
                onClicked: root.lyricsOpen = false
            }
        }
    }
}
