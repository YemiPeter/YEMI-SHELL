import QtQuick
import "../../services"
import "../../theme"
import ".."
import "../../lib/media.js" as MediaLogic

// Now playing, built on reference card 7 (with its "Now Playing" header) (Vorssaint "Now Playing") with the
// wavy progress line of cards 5 and 6 (~/Pictures/notch-references/media-cards.jpg):
// big artwork on the left; title, artist and live bars; the wave with elapsed
// and remaining time; shuffle and transport; a volume row along the bottom.
// The bottom row shows the lyric line at rest and the volume bar on hover.
Item {
    id: root

    readonly property bool hasPlayer: Media.player !== null

    // Empty state
    Column {
        anchors.centerIn: parent
        spacing: 10
        visible: !root.hasPlayer

        Icon {
            anchors.horizontalCenter: parent.horizontalCenter
            name: "music"
            size: 30
            color: Theme.textTertiary
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Nothing playing"
            color: Theme.textSecondary
            font.weight: Font.Medium
        }
    }

    // Pin keeps the island open when the pointer leaves; it lets go when the
    // island is closed or this page goes away.
    property bool pinned: false
    // The lyrics button switches the card to the lyric card (album cover
    // left, scrolling lyrics right) and back.
    property bool lyricView: false
    onPinnedChanged: pinned ? IslandState.holdOpen() : IslandState.release()
    Component.onDestruction: if (pinned) IslandState.release()
    Connections {
        target: IslandState
        function onCloseRequested() { root.pinned = false; }
    }

    HoverHandler { id: cardHover }

    Item {
        anchors.fill: parent
        visible: root.hasPlayer

        // Header (card 7): a small icon and "Now Playing" on the left. Pin,
        // settings and collapse stay hidden and slide out from the right while
        // the pointer is over the card.
        Item {
            id: header
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 22

            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                spacing: 7
                LineIcon {
                    anchors.verticalCenter: parent.verticalCenter
                    name: "grid"
                    size: 12
                    weight: 2
                    color: Theme.textTertiary
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.lyricView ? "Lyrics" : "Now Playing"
                    font.pixelSize: Theme.fontSmall + 1
                    font.weight: Font.DemiBold
                }
            }

            Row {
                id: headerButtons
                objectName: "mediaHeaderButtons"
                readonly property bool out: cardHover.hovered || root.pinned
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 2

                Repeater {
                    model: [
                        { icon: "pin", name: "mediaPin" },
                        { icon: "settings", name: "mediaSettings" },
                        { icon: "chevronUp", name: "mediaCollapse" }
                    ]
                    Item {
                        id: hb
                        required property var modelData
                        required property int index
                        objectName: modelData.name
                        width: 24
                        height: 22
                        // Slide in from the right, one after another.
                        opacity: headerButtons.out ? 1 : 0
                        transform: Translate {
                            x: headerButtons.out ? 0 : 18 + (2 - hb.index) * 6
                            Behavior on x { NumberAnimation { duration: 220 + hb.index * 40; easing.type: Easing.OutCubic } }
                        }
                        Behavior on opacity { NumberAnimation { duration: 180 + hb.index * 40 } }
                        enabled: headerButtons.out

                        signal clicked()
                        onClicked: {
                            if (index === 0) root.pinned = !root.pinned;
                            else if (index === 1) IslandState.openRequested("settings");
                            else IslandState.closeRequested();
                        }

                        LineIcon {
                            anchors.centerIn: parent
                            name: hb.modelData.icon
                            size: 13
                            weight: 2
                            color: hb.index === 0 && root.pinned ? Theme.accent
                                : hbMouse.containsMouse ? Theme.text : Theme.textSecondary
                        }
                        MouseArea {
                            id: hbMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: hb.clicked()
                        }
                    }
                }
            }
        }

        RoundedImage {
            id: art
            objectName: "mediaArt"
            anchors.left: parent.left
            anchors.top: header.bottom
            anchors.topMargin: 8
            width: 100
            height: 100
            radius: 16
            source: Media.art
        }

        Item {
            id: info
            anchors.left: art.right
            anchors.leftMargin: 16
            anchors.right: parent.right
            anchors.top: art.top
            height: art.height
            opacity: root.lyricView ? 0 : 1
            visible: opacity > 0
            enabled: !root.lyricView
            transform: Translate {
                x: root.lyricView ? -14 : 0
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 220 } }

            // Title and artist, live bars at the right (the red bars in card 7).
            Label {
                id: title
                objectName: "mediaTitle"
                anchors.left: parent.left
                anchors.right: bars.left
                anchors.rightMargin: 10
                anchors.top: parent.top
                text: Media.title
                font.pixelSize: Theme.fontTitle
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
            Label {
                id: artist
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: title.bottom
                anchors.topMargin: 2
                text: Media.artist || Media.source
                color: Theme.textSecondary
                font.pixelSize: Theme.fontSmall + 1
                elide: Text.ElideRight
            }
            Visualizer {
                id: bars
                anchors.right: parent.right
                anchors.verticalCenter: title.verticalCenter
                active: Media.playing
                bars: 3
            }

            // Elapsed - wave - remaining.
            Item {
                id: progressRow
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: artist.bottom
                anchors.topMargin: 8
                height: 18

                Label {
                    id: elapsed
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    text: Timers.formatTime(Media.position * 1000, false)
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontCaption + 1
                    font.features: { "tnum": 1 }
                }
                Label {
                    id: remaining
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: Media.length > 0 ? "-" + Timers.formatTime((Media.length - Media.position) * 1000, false) : ""
                    color: Theme.textSecondary
                    font.pixelSize: Theme.fontCaption + 1
                    font.features: { "tnum": 1 }
                }
                WaveBar {
                    objectName: "mediaWave"
                    anchors.left: elapsed.right
                    anchors.leftMargin: 10
                    anchors.right: remaining.left
                    anchors.rightMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    height: 18
                    value: Media.progress
                    playing: Media.playing
                    onSeekRequested: fraction => Media.seek(fraction)
                }
            }

            // Shuffle and transport, centred under the wave.
            Row {
                id: transportRow
                anchors.horizontalCenter: progressRow.horizontalCenter
                anchors.top: progressRow.bottom
                anchors.topMargin: 2
                spacing: 4

                IslandButton {
                    anchors.verticalCenter: parent.verticalCenter
                    opacity: Media.shuffleSupported ? 1 : 0.35
                    enabled: Media.shuffleSupported
                    icon: "shuffle"
                    iconSize: 16
                    color: Media.shuffle ? Theme.accent : Theme.textSecondary
                    onClicked: Media.toggleShuffle()
                }
                IslandButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "previous"
                    iconSize: 22
                    onClicked: Media.previous()
                }
                IslandButton {
                    id: playPauseButton
                    objectName: "mediaPlayPause"
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Media.playing ? "pause" : "play"
                    iconSize: 24
                    onClicked: Media.toggle()
                }
                IslandButton {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "next"
                    iconSize: 22
                    onClicked: Media.next()
                }
            }
        }

        // Lyric card: the song's lyrics beside the cover, the line being sung
        // bright and held in the middle, the rest dim; scrolls with the song.
        Item {
            id: lyricPane
            objectName: "mediaLyricPane"
            anchors.left: art.right
            anchors.leftMargin: 16
            anchors.right: parent.right
            anchors.top: art.top
            height: art.height
            clip: true
            opacity: root.lyricView ? 1 : 0
            visible: opacity > 0
            transform: Translate {
                x: root.lyricView ? 0 : 14
                Behavior on x { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: 220 } }

            ListView {
                id: lyricList
                objectName: "mediaLyricList"
                anchors.fill: parent
                interactive: false
                model: Lyrics.lines
                // Also depends on count: a new model resets the list to line 0,
                // and this puts it back on the line being sung.
                currentIndex: count > 0 ? Math.min(count - 1, Math.max(0, Lyrics.currentIndex)) : -1
                highlightRangeMode: ListView.StrictlyEnforceRange
                preferredHighlightBegin: height / 2 - 11
                preferredHighlightEnd: height / 2 + 11
                highlightMoveDuration: 380
                spacing: 4
                visible: Lyrics.lines.length > 0

                delegate: Label {
                    required property var modelData
                    required property int index
                    readonly property bool sung: index === Lyrics.currentIndex
                    width: ListView.view.width
                    text: (modelData.text || "").trim() || "\u266A"
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    color: sung ? Theme.text : Theme.textTertiary
                    font.pixelSize: sung ? Theme.fontBody + 1 : Theme.fontSmall + 1
                    font.weight: sung ? Font.DemiBold : Font.Medium
                    Behavior on color { ColorAnimation { duration: 250 } }
                }
            }
            Label {
                anchors.centerIn: parent
                visible: Lyrics.lines.length === 0
                text: Settings.showLyrics ? "No lyrics for this song" : "Lyrics are off (Settings)"
                color: Theme.textTertiary
                font.pixelSize: Theme.fontSmall + 1
            }
        }

        // Bottom row (card 7's volume spot): the lyric line at rest when the
        // song has synced lyrics; the Mac-style volume bar (quiet speaker,
        // slider, loud speaker) while the pointer is over the card, or when
        // there are no lyrics (lib/media.js bottomRow).
        Item {
            id: bottomRow
            objectName: "mediaBottomRow"
            readonly property string showing: MediaLogic.bottomRow(cardHover.hovered || root.lyricView,
                Settings.showLyrics && Lyrics.lines.length > 0)
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: art.bottom
            anchors.topMargin: 10
            height: 22
            clip: true

            Label {
                id: lyricLine
                objectName: "mediaLyric"
                anchors.fill: parent
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: MediaLogic.lyricText(Lyrics.lines, Lyrics.currentIndex)
                font.pixelSize: Theme.fontSmall + 1
                font.weight: Font.DemiBold
                elide: Text.ElideRight
                opacity: bottomRow.showing === "lyric" ? 1 : 0
                visible: opacity > 0
                transform: Translate {
                    y: bottomRow.showing === "lyric" ? 0 : -8
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }
                Behavior on opacity { NumberAnimation { duration: 200 } }

                // Each new line blurs and fades in.
                property real blur: 0
                layer.enabled: blur > 0.01
                layer.effect: BlurEffect { amount: lyricLine.blur }
                onTextChanged: lyricIn.restart()
                ParallelAnimation {
                    id: lyricIn
                    NumberAnimation { target: lyricLine; property: "blur"; from: Theme.swapBlur; to: 0; duration: 300; easing.type: Easing.OutCubic }
                    NumberAnimation { target: lyricLine; property: "scale"; from: 0.96; to: 1; duration: 300; easing.type: Easing.OutCubic }
                }
            }

            Item {
                id: volumeRow
                objectName: "mediaVolumeRow"
                anchors.fill: parent
                // Where the play/pause button ends, in this row's coordinates:
                // the volume stops there (owner's ask), not at the lyrics button.
                readonly property real playEnd: {
                    // dependencies, so this follows the layout
                    info.x; info.width; transportRow.x; transportRow.width; playPauseButton.x; playPauseButton.width; width;
                    return playPauseButton.mapToItem(volumeRow, playPauseButton.width, 0).x;
                }
                opacity: bottomRow.showing === "volume" ? 1 : 0
                visible: opacity > 0
                transform: Translate {
                    y: bottomRow.showing === "volume" ? 0 : 8
                    Behavior on y { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }
                Behavior on opacity { NumberAnimation { duration: 200 } }

                // Quiet speaker; click mutes.
                Item {
                    id: quiet
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: 22
                    height: 22
                    LineIcon {
                        anchors.centerIn: parent
                        name: Audio.muted ? "volumeMute" : "volumeLow"
                        size: 14
                        color: muteMouse.containsMouse ? Theme.text : Theme.textSecondary
                    }
                    MouseArea {
                        id: muteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Audio.toggleMute()
                    }
                }
                IslandBar {
                    id: volumeBar
                    objectName: "mediaVolume"
                    // From the quiet speaker on the left to the loud speaker,
                    // which ends in line with the play/pause button.
                    anchors.left: quiet.right
                    anchors.leftMargin: 6
                    anchors.right: loud.left
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    implicitHeight: volumeArea.containsMouse || volumeArea.pressed ? 7 : 5
                    value: Audio.muted ? 0 : Audio.volume
                    fillColor: Theme.text
                }
                MouseArea {
                    id: volumeArea
                    anchors.fill: volumeBar
                    anchors.topMargin: -8
                    anchors.bottomMargin: -8
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPressed: mouse => Audio.setVolume(mouse.x / width)
                    onPositionChanged: mouse => { if (pressed) Audio.setVolume(mouse.x / width); }
                }
                // Loud speaker.
                LineIcon {
                    id: loud
                    objectName: "mediaLoud"
                    x: volumeRow.playEnd - width
                    anchors.verticalCenter: parent.verticalCenter
                    name: "volumeHigh"
                    size: 14
                    color: Theme.textSecondary
                }
                // Lyrics button (card 7's speech bubble, right of the volume):
                // switches to the lyric card and back. Lyrics on/off itself is
                // in the Settings tab (Flags.islandLyrics).
                Item {
                    id: lyricsButton
                    objectName: "mediaLyricsButton"
                    // At the far right.
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 14
                    height: 22
                    signal clicked()
                    onClicked: root.lyricView = !root.lyricView
                    LineIcon {
                        anchors.centerIn: parent
                        name: "lyrics"
                        size: 14
                        color: root.lyricView ? Theme.accent
                            : lyricsMouse.containsMouse ? Theme.text : Theme.textSecondary
                    }
                    MouseArea {
                        id: lyricsMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: lyricsButton.clicked()
                    }
                }
            }
        }
    }
}
