import QtQuick
import "../../services"
import "../../theme"
import ".."

// Now playing, built on reference card 7 (Vorssaint "Now Playing") with the
// wavy progress line of cards 5 and 6 (~/Pictures/notch-references/media-cards.jpg):
// big artwork on the left; title, artist and live bars; the wave with elapsed
// and remaining time; shuffle and transport; a volume row along the bottom.
// No lyrics here yet (they come later).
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

    Item {
        anchors.fill: parent
        visible: root.hasPlayer

        RoundedImage {
            id: art
            objectName: "mediaArt"
            anchors.left: parent.left
            anchors.top: parent.top
            width: 124
            height: 124
            radius: 18
            source: Media.art
        }

        Item {
            id: info
            anchors.left: art.right
            anchors.leftMargin: 18
            anchors.right: parent.right
            anchors.top: art.top
            height: art.height

            // Title and artist, live bars at the right (the red bars in card 7).
            Label {
                id: title
                objectName: "mediaTitle"
                anchors.left: parent.left
                anchors.right: bars.left
                anchors.rightMargin: 10
                anchors.top: parent.top
                anchors.topMargin: 2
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
                anchors.topMargin: 12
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
                anchors.horizontalCenter: progressRow.horizontalCenter
                anchors.top: progressRow.bottom
                anchors.topMargin: 6
                spacing: 8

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
                    objectName: "mediaPlayPause"
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Media.playing ? "pause" : "play"
                    iconSize: 28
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

        // Volume row along the bottom (card 7): mute, slider, the player's name.
        Item {
            id: volumeRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: art.bottom
            anchors.topMargin: 14
            height: 22

            IslandButton {
                id: muteButton
                anchors.left: parent.left
                anchors.leftMargin: -6
                anchors.verticalCenter: parent.verticalCenter
                icon: Audio.muted || Audio.volume === 0 ? "volumeOff" : "volume"
                iconSize: 15
                color: Theme.textSecondary
                onClicked: Audio.toggleMute()
            }
            IslandBar {
                id: volumeBar
                objectName: "mediaVolume"
                anchors.left: muteButton.right
                anchors.leftMargin: 4
                anchors.right: sourceLabel.left
                anchors.rightMargin: 16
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
            Label {
                id: sourceLabel
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, 120)
                text: Media.source
                color: Theme.textTertiary
                font.pixelSize: Theme.fontCaption + 1
                elide: Text.ElideRight
            }
        }
    }
}
