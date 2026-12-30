// YEMI-Shell: the island's music card, Droppy style (owner's pick, 2026-12-23; frames in
// docs/island-reference/phase2/droppy-music/). Opened from the floating icon bar (Music).
// Resting: cover, title with a lyrics key, artist, bars; elapsed, the line, remaining; previous, play,
// next, output (no star: players share no "like"; owner, 2026-12-23). The output key adds the speakers
// under the controls, inside the card: a volume line, then every speaker (more than four scroll). The
// lyrics key squeezes the card (title cut, output hidden) and slides a see-through panel in on the right:
// one big line in the middle, the ones around it fading, close at the top right. Everything opens and
// closes with an ease, as Droppy does. A long title scrolls while the pointer is on it. With two or more players
// open, a pill left of the controls names the one shown and a tap switches to the next. With nothing
// playing the idle face shows the last song played and the ones before it (a tap plays one again).
// Not taken from the reference (owner): the player badge on the cover, the camera.
import QtQuick
import QtQuick.Effects
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.qi.services
import qs.qi.rosa.services
import "../../island-shelf"
import "notchmusic.js" as NM
import "../notchwidgets" as NotchWidgets
import "../islandstyle.js" as ST
import "../../../modules/island/components" as Isl
import "../../../services" as QsServices
import "../../../services/recentmusic.js" as RecentMusicJs
import "../../../singletons" as QsSingletons

Item {
    id: root
    objectName: "notchMusic"
    property bool shown: true
    property real u: 1
    property bool outputsOpen: false
    property bool lyricsOpen: false
    property string waveTrack: "groove"   // the unplayed part: a fading 2 px groove (owner's pick)
    readonly property Item hero: artShown ? bigCover : cover   // rosa's island media view morphs from the cover
    // Layout B (owner, 2026-12-25): the artwork on its own square card beside the player card; it steps
    // aside for the lyrics and while nothing plays (the record has the one card).
    readonly property bool artShown: !idle && !lyricsOpen
    readonly property real inPad: p(NM.IN)
    function p(x) { return Math.round(x * u) }

    readonly property var outputList: NM.outputs(Pipewire.nodes.values, Pipewire.defaultAudioSink)
    readonly property var wantSize: NM.size(u, outputsOpen, lyricsOpen, outputList.length, idle)
    // The idle card's look: "depth" (3D, now), "clay" or "glass" (notchmusic.js LOOKS; a setting later).
    property string look: "depth"
    readonly property var lk: NM.look(look)
    onShownChanged: if (!shown) { outputsOpen = false; lyricsOpen = false }
    onLyricsOpenChanged: if (lyricsOpen) outputsOpen = false

    PwObjectTracker { objects: root.outputsOpen ? root.outputList : [] }

    // A raised round key for the idle card: a face lit from above, a rim light, a shadow under it; it
    // sinks a little when pressed. `main` is the bright play key. Colours from the look (notchmusic.js).
    component Key3D: Item {
        id: key
        property real d: root.p(32)
        property string icon
        property string label
        property bool main: false
        signal activated()
        readonly property var c: main ? root.lk.main : root.lk.key
        readonly property bool down: keyTap.pressed
        width: d; height: d + root.p(root.lk.shadowY)
        opacity: enabled ? 1 : 0.38
        Behavior on opacity { NumberAnimation { duration: 160 } }
        Rectangle {   // the shadow under it
            x: 0; y: root.p(root.lk.shadowY)
            width: key.d; height: key.d; radius: width / 2
            color: key.c.shadow
        }
        Rectangle {   // the face
            id: keyFace
            width: key.d; height: key.d; radius: width * root.lk.radius
            y: key.down ? root.p(root.lk.shadowY) * 0.7 : 0
            Behavior on y { NumberAnimation { duration: 90 } }
            scale: keyHover.hovered && key.enabled && !key.down ? 1.05 : 1
            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            gradient: Gradient {
                GradientStop { position: 0; color: key.down ? key.c.bottom : key.c.top }
                GradientStop { position: 1; color: key.down ? key.c.top : key.c.bottom }
            }
            border.width: 1; border.color: "#14ffffff"
            Rectangle {   // the rim light along the top
                anchors.fill: parent; anchors.margins: 1
                radius: width / 2
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.alpha(key.c.rim, 0.35) }
                    GradientStop { position: 0.35; color: "transparent" }
                }
            }
            ShelfIcon { anchors.centerIn: parent; size: Math.round(key.d * 0.42); icon: key.icon; color: key.c.ink }
        }
        HoverHandler { id: keyHover; enabled: key.enabled; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: keyTap; enabled: key.enabled; onTapped: key.activated() }
        Accessible.role: Accessible.Button; Accessible.name: key.label
    }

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

    readonly property int easeMs: SettingsPreferences.accessibility.reduceMotion ? 0 : 300
    property bool idle: NM.isIdle(MprisState.hasPlayer, title, playing)
    onIdleChanged: if (idle) { outputsOpen = false; lyricsOpen = false }

    // ---- the artwork card and the player's card (lifted, the island's one design) ----------------------
    NotchWidgets.LiftCard {
        id: artCard
        objectName: "notchMusicArtCard"
        u: root.u
        width: root.p(NM.ART); height: width
        opacity: root.artShown ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: root.easeMs } }
        RectangularShadow {
            anchors.fill: bigCover; radius: bigCover.radius
            offset.y: root.p(4); blur: root.p(14); color: ST.C.shadowSoft
        }
        ClippingRectangle {
            id: bigCover
            objectName: "notchMusicBigCover"
            anchors.fill: parent; anchors.margins: root.p(10)
            radius: root.p(14)
            color: "#1c1c1f"
            Image {
                id: bigArt
                anchors.fill: parent
                source: root.art
                sourceSize: Qt.size(320, 320)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true; mipmap: true
            }
            ShelfIcon { anchors.centerIn: parent; visible: bigArt.status !== Image.Ready; size: root.p(40); icon: "notch/music.svg"; color: "#8e8e93" }
        }
    }
    NotchWidgets.LiftCard {
        id: playerCard
        objectName: "notchMusicPlayerCard"
        u: root.u
        x: root.artShown ? artCard.width + root.p(NM.GAP) : 0
        width: root.lyricsOpen ? card.width + 2 * root.inPad : root.width - x
        height: card.height + 2 * root.inPad
        Behavior on x { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
    }

    // ---- the card -----------------------------------------------------------------------------------
    Item {
        id: card
        objectName: "notchMusicCard"
        x: playerCard.x + root.inPad; y: root.inPad
        width: root.lyricsOpen ? root.p(NM.CARD_SQ) - root.p(14) : root.width - x - root.inPad
        height: root.p(NM.CARD_H) + outputsBox.height + (root.idle ? root.p(NM.IDLE_EXTRA) : 0)
        Behavior on height { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }

        // the playing face fades out for the idle face
        Item {
            id: face
            anchors.fill: parent
            opacity: root.idle ? 0 : 1
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: root.easeMs } }

        // top: cover, title + lyrics key, artist, bars
        ClippingRectangle {
            id: cover
            objectName: "notchMusicCover"
            // the big artwork card shows the cover; this small one is back while the lyrics are open
            width: root.artShown ? 0 : root.p(46); height: root.p(46); radius: root.p(10)
            visible: width > 0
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
            anchors.left: cover.right; anchors.leftMargin: root.artShown ? 0 : root.p(12)
            anchors.right: root.lyricsOpen ? parent.right : meter.left; anchors.rightMargin: root.p(8)
            anchors.verticalCenter: cover.verticalCenter
            spacing: root.p(3)
            Row {
                width: parent.width
                spacing: root.p(7)
                // the title: cut with "…" at rest; while the pointer is on it a long title scrolls
                Item {
                    id: titleBox
                    objectName: "notchMusicTitleBox"
                    width: Math.min(titleText.implicitWidth, parent.width - lyricsKey.width - parent.spacing)
                    height: titleText.implicitHeight
                    clip: true
                    readonly property real overflow: NM.scrollDistance(titleText.implicitWidth, width)
                    readonly property bool scrolling: titleHover.hovered && overflow > 0 && root.easeMs > 0
                    onScrollingChanged: if (!scrolling) { marquee.stop(); titleText.x = 0 } else marquee.restart()
                    onOverflowChanged: if (scrolling) marquee.restart()
                    Text {
                        id: titleText
                        objectName: "notchMusicTitle"
                        width: titleBox.scrolling ? implicitWidth : titleBox.width
                        text: root.title
                        color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                        font.family: ShelfStyle.displayFamily; font.pixelSize: root.p(15); font.weight: Font.DemiBold
                    }
                    SequentialAnimation {
                        id: marquee
                        loops: Animation.Infinite
                        PauseAnimation { duration: 500 }
                        NumberAnimation { target: titleText; property: "x"; to: -titleBox.overflow; duration: NM.scrollMs(titleBox.overflow); easing.type: Easing.InOutSine }
                        PauseAnimation { duration: 1100 }
                        NumberAnimation { target: titleText; property: "x"; to: 0; duration: 420; easing.type: Easing.OutCubic }
                    }
                    HoverHandler { id: titleHover }
                }
                // the lyrics key: a small sheet with text lines (white when the lyrics are open)
                Rectangle {
                    id: lyricsKey
                    objectName: "notchMusicLyricsKey"
                    anchors.verticalCenter: titleBox.verticalCenter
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
            visible: opacity > 0.01
            anchors.right: parent.right; anchors.top: parent.top; anchors.topMargin: root.p(4)
            width: root.p(26); height: root.p(18)
            opacity: root.lyricsOpen ? 0 : root.playing ? 0.85 : 0.3
            Behavior on opacity { NumberAnimation { duration: root.easeMs / 2 } }
            tint: root.accent
        }

        // middle: elapsed, the line, remaining
        Item {
            id: progress
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: cover.bottom; anchors.topMargin: root.p(10)
            height: root.p(16)
            Text {
                id: elapsed
                objectName: "notchMusicElapsed"
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: root.p(32)
                text: NM.timeText(seekBar.dragging ? seekBar.dragValue : MprisState.position)
                color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
            }
            // the line: the owner's wavy progress line from the island's media tab (modules/island WaveBar),
            // in the album's colour; it travels while playing and flattens when paused; click or drag to seek
            Isl.WaveBar {
                id: seekBar
                objectName: "notchMusicSeek"
                anchors.left: elapsed.right; anchors.right: remaining.left
                anchors.leftMargin: root.p(6); anchors.rightMargin: root.p(8)
                anchors.verticalCenter: parent.verticalCenter
                height: root.p(18)
                readonly property real length: Math.max(0, MprisState.length)
                readonly property bool dragging: shownValue !== value
                readonly property real dragValue: shownValue * length
                value: length > 0 ? Math.max(0, Math.min(1, MprisState.position / length)) : 0
                playing: root.playing
                color: root.accent
                trackStyle: root.waveTrack
                trackColor: "white"
                enabled: MprisState.canSeek && length > 0
                onSeekRequested: fraction => MprisState.seek(fraction * length)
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

        // bottom: previous / play / next, output (output hides beside the lyrics)
        Item {
            id: controls
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: progress.bottom; anchors.topMargin: root.p(6)
            height: root.p(38)
            // raised round keys (the island's one design): previous / play-pause (filled, the wallpaper's
            // colour) / next
            Row {
                objectName: "notchMusicTransport"
                anchors.centerIn: parent
                spacing: root.lyricsOpen ? root.p(10) : root.p(18)
                Behavior on spacing { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
                NotchWidgets.RaisedKey {
                    objectName: "notchMusicPrev"
                    anchors.verticalCenter: parent.verticalCenter
                    size: root.p(32); filled: false; glyph: "\u{f04ae}"
                    active: MprisState.canGoPrevious; opacity: active ? 1 : 0.45
                    onPressed: MprisState.previous()
                    Accessible.name: "Previous"
                }
                NotchWidgets.RaisedKey {
                    objectName: "notchMusicPlay"
                    anchors.verticalCenter: parent.verticalCenter
                    size: root.p(40); accent: root.accent; glyph: root.playing ? "\u{f03e4}" : "\u{f040a}"
                    active: MprisState.canTogglePlaying
                    onPressed: MprisState.togglePlaying()
                    Accessible.name: root.playing ? "Pause" : "Play"
                }
                NotchWidgets.RaisedKey {
                    objectName: "notchMusicNext"
                    anchors.verticalCenter: parent.verticalCenter
                    size: root.p(32); filled: false; glyph: "\u{f04ad}"
                    active: MprisState.canGoNext; opacity: active ? 1 : 0.45
                    onPressed: MprisState.next()
                    Accessible.name: "Next"
                }
            }
            // with two or more players open: the shown player's name; a tap shows the next (owner, 2026-12-26)
            Rectangle {
                id: playerPill
                objectName: "notchMusicPlayerSwitch"
                readonly property bool wanted: MprisState.players.length > 1
                opacity: wanted && !root.lyricsOpen ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: root.easeMs / 2 } }
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
                width: Math.min(pillRow.implicitWidth + root.p(16), root.p(92)); height: root.p(26); radius: height / 2
                color: pillHover.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
                Row {
                    id: pillRow
                    anchors.centerIn: parent; spacing: root.p(4)
                    Text { text: "\u{f04e1}"; font.family: ST.ICON_FONT; font.pixelSize: root.p(13); color: "#c8c8cc"; anchors.verticalCenter: parent.verticalCenter }
                    Text {
                        objectName: "notchMusicPlayerName"
                        text: NM.playerName(MprisState.identity)
                        width: Math.min(implicitWidth, root.p(66)); elide: Text.ElideRight
                        color: "#e8e8ea"; font.family: ShelfStyle.textFamily; font.pixelSize: root.p(11); font.weight: Font.DemiBold
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
                HoverHandler { id: pillHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: MprisState.selectPlayer(NM.nextPlayer(MprisState.players, MprisState.activePlayer)) }
                Accessible.role: Accessible.Button; Accessible.name: "Switch player"
            }
            ShelfButton {
                objectName: "notchMusicOutput"
                opacity: root.lyricsOpen ? 0 : 1
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: root.easeMs / 2 } }
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                implicitWidth: root.p(30); implicitHeight: root.p(30); iconSize: root.p(17)
                radius: width / 2
                flat: !root.outputsOpen; selected: root.outputsOpen; selectedColor: "#3a3a3f"
                icon: "laptop.png"; foreground: "#e8e8ea"
                accessibleLabel: "Sound output"
                onClicked: root.outputsOpen = !root.outputsOpen
            }
        }

        // the speakers, under the controls, inside the card: the volume, then every speaker. The box grows
        // and shrinks with an ease; the speakers fade in after it.
        Item {
            id: outputsBox
            objectName: "notchMusicOutputs"
            anchors.top: controls.bottom; anchors.topMargin: root.p(4)
            width: parent.width
            clip: true
            readonly property int rows: NM.outputRows(root.outputList.length)
            height: root.outputsOpen ? root.p(NM.VOLUME_ROW) + rows * root.p(NM.OUTPUT_ROW) : 0
            visible: height > 0.5
            Behavior on height { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
            opacity: root.outputsOpen ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: root.easeMs } }

            // the volume of the speaker in use (Alcove and Droppy show it here)
            Item {
                id: volumeRow
                objectName: "notchMusicVolume"
                width: parent.width; height: root.p(NM.VOLUME_ROW)
                readonly property var sink: Pipewire.defaultAudioSink
                readonly property bool ready: !!sink && !!sink.audio
                readonly property real level: ready ? sink.audio.volume : 0
                readonly property bool muted: ready && sink.audio.muted
                ShelfButton {
                    id: muteKey
                    objectName: "notchMusicMute"
                    anchors.left: parent.left; anchors.leftMargin: root.p(4); anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: root.p(26); implicitHeight: root.p(26); iconSize: root.p(15); radius: width / 2; flat: true
                    icon: volumeRow.muted || volumeRow.level <= 0.001 ? "notch/volume-x.svg" : "notch/volume-2.svg"
                    foreground: "#d0d0d4"
                    enabled: volumeRow.ready
                    accessibleLabel: volumeRow.muted ? "Unmute" : "Mute"
                    onClicked: { QsServices.VolumeOrigin.show("sink", volumeRow.level, !volumeRow.muted); volumeRow.sink.audio.muted = !volumeRow.sink.audio.muted }
                }
                ShelfSlider {
                    id: volumeSlider
                    objectName: "notchMusicVolumeSlider"
                    anchors.left: muteKey.right; anchors.leftMargin: root.p(4)
                    anchors.right: volumeText.left; anchors.rightMargin: root.p(6)
                    anchors.verticalCenter: parent.verticalCenter
                    from: 0; to: 1; stepSize: 0.01
                    enabled: volumeRow.ready
                    value: volumeRow.level
                    opacity: volumeRow.muted ? 0.45 : 1
                    // marked as the island's own change: the side pill shows it, not the island strip
                    onMoved: { QsServices.VolumeOrigin.show("sink", value, volumeRow.muted && !(value > 0)); volumeRow.sink.audio.volume = value; if (volumeRow.muted && value > 0) volumeRow.sink.audio.muted = false }
                    Accessible.name: "Volume"
                }
                Text {
                    id: volumeText
                    anchors.right: parent.right; anchors.rightMargin: root.p(6); anchors.verticalCenter: parent.verticalCenter
                    width: root.p(34); horizontalAlignment: Text.AlignRight
                    text: volumeRow.ready ? Math.round(volumeRow.level * 100) + "%" : ""
                    color: "#9a9aa0"; font.pixelSize: root.p(11); font.family: ShelfStyle.textFamily; font.features: ({ tnum: 1 })
                }
            }

            ListView {
                id: outputs
                objectName: "notchMusicOutputList"
                anchors.top: volumeRow.bottom
                width: parent.width
                height: outputsBox.rows * root.p(NM.OUTPUT_ROW)
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                interactive: root.outputList.length > NM.MAX_ROWS
                ScrollBar.vertical: ShelfScrollBar { policy: outputs.interactive ? ScrollBar.AsNeeded : ScrollBar.AlwaysOff }
                model: root.outputsOpen ? root.outputList : []
                delegate: Item {
                    required property var modelData
                    required property int index
                    readonly property bool current: modelData === Pipewire.defaultAudioSink
                    objectName: "notchMusicOutputRow" + index
                    width: outputs.width; height: root.p(NM.OUTPUT_ROW)
                    opacity: 0
                    Component.onCompleted: opacity = 1
                    Behavior on opacity { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
                    Rectangle {
                        anchors.fill: parent; anchors.topMargin: root.p(3); anchors.bottomMargin: root.p(3)
                        anchors.rightMargin: outputs.interactive ? root.p(8) : 0
                        radius: height / 2
                        color: rowHover.hovered ? "#2a2a2e" : "#1c1c1f"
                        Behavior on color { ColorAnimation { duration: 120 } }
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
                anchors.top: volumeRow.bottom
                visible: root.outputList.length === 0
                width: parent.width; height: root.p(NM.OUTPUT_ROW)
                verticalAlignment: Text.AlignVCenter; horizontalAlignment: Text.AlignHCenter
                text: "No speakers found"; color: "#8e8e93"; font.pixelSize: root.p(12)
            }
        }
        } // face

        // ---- nothing playing (owner, 2026-12-24) ------------------------------------------------------------
        // A raised, 3D face (the look can turn clay or glass later: `look`). The dark record with its
        // breathing halo (the owner's favourite) holds the last song's cover as its label; beside it "Last
        // played", the song, and raised previous / play-pause / next keys (play carries on a paused player,
        // or starts the last song again). Under them the songs before it; a tap plays one. Nothing
        // remembered yet: the record, "Nothing playing" and the keys, centred.
        Item {
            id: idleFace
            objectName: "notchMusicIdle"
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
            height: root.p(NM.CARD_H + NM.IDLE_EXTRA)
            opacity: root.idle ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration: root.easeMs } }
            readonly property var last: QsServices.RecentMusic.last
            readonly property var before: QsServices.RecentMusic.list.slice(1, 4)
            readonly property bool remembered: !!last

            // the record
            Item {
                id: disc
                objectName: "notchMusicRecord"
                width: root.p(idleFace.remembered ? 96 : 64); height: width
                x: idleFace.remembered ? root.p(6) : (idleFace.width - width) / 2
                y: root.p(idleFace.remembered ? 10 : 6)
                Rectangle {   // the breathing halo
                    anchors.centerIn: parent
                    width: parent.width + root.p(12); height: width; radius: width / 2
                    color: "transparent"; border.width: root.p(2); border.color: root.accent
                    opacity: 0.12
                    SequentialAnimation on opacity {
                        running: root.idle && root.watching && root.easeMs > 0
                        loops: Animation.Infinite
                        NumberAnimation { to: root.lk.halo; duration: 1800; easing.type: Easing.InOutSine }
                        NumberAnimation { to: 0.08; duration: 1800; easing.type: Easing.InOutSine }
                    }
                }
                Rectangle {   // its shadow on the card
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.p(root.lk.shadowY * 2)
                    width: parent.width; height: width; radius: width / 2
                    color: "#000000"; opacity: 0.7
                }
                Rectangle {   // the face: lit from above
                    anchors.fill: parent
                    radius: width / 2
                    gradient: Gradient {
                        GradientStop { position: 0; color: root.lk.record.top }
                        GradientStop { position: 1; color: root.lk.record.bottom }
                    }
                    border.width: 1; border.color: "#1affffff"
                    Repeater {   // the grooves
                        model: [0.9, 0.78, 0.66]
                        Rectangle {
                            required property real modelData
                            anchors.centerIn: parent
                            width: disc.width * modelData; height: width; radius: width / 2
                            color: "transparent"; border.width: 1; border.color: root.lk.record.groove
                        }
                    }
                    Rectangle {   // the sheen across the top
                        anchors.fill: parent; anchors.margins: 1
                        radius: width / 2
                        gradient: Gradient {
                            GradientStop { position: 0; color: root.lk.record.sheen }
                            GradientStop { position: 0.5; color: "transparent" }
                        }
                    }
                }
                ClippingRectangle {   // the label: the last song's cover, else a note
                    anchors.centerIn: parent
                    width: disc.width * 0.44; height: width; radius: width / 2
                    color: "#2a2a30"
                    border.width: 1; border.color: "#26ffffff"
                    Image {
                        id: labelArt
                        anchors.fill: parent
                        source: idleFace.last ? idleFace.last.art : ""
                        sourceSize: Qt.size(120, 120)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    ShelfIcon { anchors.centerIn: parent; visible: labelArt.status !== Image.Ready; size: root.p(14); icon: "notch/music.svg"; color: "#9a9aa0" }
                }
                Rectangle {   // the spindle
                    anchors.centerIn: parent
                    width: root.p(6); height: width; radius: width / 2
                    color: "#0b0b0c"; border.width: 1; border.color: "#33ffffff"
                }
                HoverHandler { enabled: !!idleFace.last && !!idleFace.last.uri; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: !!idleFace.last && !!idleFace.last.uri; onTapped: QsServices.RecentMusic.play(idleFace.last) }
            }

            // the song beside the record (or "Nothing playing" under it)
            Column {
                id: songText
                x: idleFace.remembered ? disc.x + disc.width + root.p(22) : 0
                width: idleFace.width - x
                y: idleFace.remembered ? root.p(8) : disc.y + disc.height + root.p(10)
                spacing: root.p(1)
                Text {
                    visible: idleFace.remembered
                    text: "Last played"
                    color: "#8e8e93"; font.family: ShelfStyle.textFamily; font.pixelSize: root.p(10.5); font.weight: Font.DemiBold
                }
                Text {
                    objectName: "notchMusicIdleTitle"
                    width: parent.width
                    horizontalAlignment: idleFace.remembered ? Text.AlignLeft : Text.AlignHCenter
                    text: idleFace.remembered ? idleFace.last.title : "Nothing playing"
                    color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                    font.family: ShelfStyle.displayFamily; font.pixelSize: root.p(15); font.weight: Font.DemiBold
                }
                Text {
                    width: parent.width
                    visible: idleFace.remembered && text !== ""
                    text: RecentMusicJs.subline(idleFace.last)
                    color: "#9a9aa0"; elide: Text.ElideRight; textFormat: Text.PlainText
                    font.family: ShelfStyle.textFamily; font.pixelSize: root.p(12)
                }
            }

            // previous / play-pause / next, raised
            Row {
                id: idleKeys
                objectName: "notchMusicIdleControls"
                x: idleFace.remembered ? songText.x : (idleFace.width - width) / 2
                y: idleFace.remembered ? root.p(64) : songText.y + songText.height + root.p(10)
                spacing: root.p(12)
                Key3D {
                    objectName: "notchMusicIdlePrevious"
                    anchors.verticalCenter: parent.verticalCenter
                    d: root.p(32); icon: "notch/skip-back.svg"; label: "Previous track"
                    enabled: MprisState.canGoPrevious
                    onActivated: MprisState.previous()
                }
                Key3D {
                    objectName: "notchMusicResume"
                    anchors.verticalCenter: parent.verticalCenter
                    d: root.p(40); main: true
                    icon: root.playing ? "notch/pause.svg" : "notch/play.svg"
                    label: root.playing ? "Pause" : "Play"
                    enabled: MprisState.canTogglePlaying || (!!idleFace.last && !!idleFace.last.uri)
                    onActivated: {
                        if (MprisState.canTogglePlaying) MprisState.togglePlaying();
                        else QsServices.RecentMusic.play(idleFace.last);
                    }
                }
                Key3D {
                    objectName: "notchMusicIdleNext"
                    anchors.verticalCenter: parent.verticalCenter
                    d: root.p(32); icon: "notch/skip-forward.svg"; label: "Next track"
                    enabled: MprisState.canGoNext
                    onActivated: MprisState.next()
                }
            }

            // the songs before it
            Row {
                id: recentRow
                objectName: "notchMusicRecent"
                visible: idleFace.remembered && idleFace.before.length > 0
                anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                spacing: root.p(8)
                readonly property real chipW: (width - 2 * spacing) / 3
                Repeater {
                    model: idleFace.before
                    Rectangle {
                        required property var modelData
                        required property int index
                        objectName: "notchMusicRecent" + index
                        width: recentRow.chipW; height: root.p(40); radius: root.p(13)
                        gradient: Gradient {
                            GradientStop { position: 0; color: chipHover.hovered && modelData.uri ? "#2c2c31" : "#202024" }
                            GradientStop { position: 1; color: chipHover.hovered && modelData.uri ? "#1e1e22" : "#151518" }
                        }
                        border.width: 1; border.color: "#12ffffff"
                        ClippingRectangle {
                            id: chipCover
                            anchors.left: parent.left; anchors.leftMargin: root.p(6); anchors.verticalCenter: parent.verticalCenter
                            width: root.p(28); height: width; radius: root.p(7)
                            color: "#2a2a2e"
                            Image {
                                id: chipArt
                                anchors.fill: parent
                                source: modelData.art || ""
                                sourceSize: Qt.size(80, 80)
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                            ShelfIcon { anchors.centerIn: parent; visible: chipArt.status !== Image.Ready; size: root.p(12); icon: "notch/music.svg"; color: "#8e8e93" }
                        }
                        Column {
                            anchors.left: chipCover.right; anchors.leftMargin: root.p(8)
                            anchors.right: parent.right; anchors.rightMargin: root.p(8)
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                width: parent.width
                                text: modelData.title
                                color: "white"; elide: Text.ElideRight; textFormat: Text.PlainText
                                font.family: ShelfStyle.textFamily; font.pixelSize: root.p(11.5); font.weight: Font.DemiBold
                            }
                            Text {
                                width: parent.width
                                text: modelData.artist || modelData.player || ""
                                color: "#8e8e93"; elide: Text.ElideRight; textFormat: Text.PlainText
                                font.family: ShelfStyle.textFamily; font.pixelSize: root.p(10.5)
                            }
                        }
                        HoverHandler { id: chipHover; enabled: !!modelData.uri; cursorShape: Qt.PointingHandCursor }
                        TapHandler { enabled: !!modelData.uri; onTapped: QsServices.RecentMusic.play(modelData) }
                    }
                }
            }
        }
    }

    // ---- the lyrics, on the right ---------------------------------------------------------------------
    Rectangle {   // the divider (unused since layout B: the lyrics are their own card)
        visible: false
        opacity: lyricsPanel.opacity
        x: playerCard.x + playerCard.width + root.p(4)
        anchors.verticalCenter: lyricsPanel.verticalCenter
        width: 1; height: lyricsPanel.height * 0.62
        color: "#33ffffff"
    }
    Rectangle {
        id: lyricsPanel
        objectName: "notchMusicLyrics"
        x: playerCard.x + playerCard.width + root.p(NM.GAP)
        width: root.width - x
        y: 0; height: playerCard.height
        radius: root.p(ST.R.card)
        color: "transparent"
        NotchWidgets.LiftCard { anchors.fill: parent; z: -1; u: root.u }
        opacity: root.lyricsOpen ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: root.easeMs } }
        // slides in from the card's side as the card squeezes (Droppy)
        transform: Translate {
            x: root.lyricsOpen ? 0 : -root.p(24)
            Behavior on x { NumberAnimation { duration: root.easeMs; easing.type: Easing.OutCubic } }
        }
        clip: true
        readonly property int line: NM.lyricIndex(LyricsState.lines, LyricsState.synced, MprisState.position)

        ListView {
            id: lyricLines
            anchors.fill: parent
            anchors.leftMargin: root.p(18); anchors.rightMargin: root.p(18)
            anchors.topMargin: root.p(30); anchors.bottomMargin: root.p(6)   // clear of the close key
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
                objectName: "notchMusicLyricsClose"
                implicitWidth: root.p(22); implicitHeight: root.p(22); iconSize: root.p(11); radius: width / 2
                icon: "notch/x.svg"; foreground: "#d0d0d4"
                accessibleLabel: "Close lyrics"
                onClicked: root.lyricsOpen = false
            }
        }
    }
}
