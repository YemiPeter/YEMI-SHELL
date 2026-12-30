// YEMI-Shell: the island's Sound sources page (owner, 2026-12-25), in place of rosa's (page 10, AudioShelf):
// every app's volume and mute, apps using a microphone, the 200 % boost and reset (rosa's), plus where the sound
// goes (the speaker choice from Music) and the all-sound volume. Three looks, all built, one shown
// (Flags.islandSoundLook; a Settings switch comes later): B "devices" (default), A "desk", C "list".
// Data: Pipewire through Quickshell; apps grouped by rosa's AudioApps. Words and sums in notchsound.js.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Pipewire
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchsound.js" as S

Item {
    id: sound
    objectName: "notchSound"
    property real u: 1
    readonly property var wantSize: S.size(u)
    readonly property string look: S.normLook(QsSingletons.Flags.islandSoundLook)
    readonly property color accent: QsSingletons.Theme.vermLit
    property bool mics: false          // apps using a microphone instead of apps playing
    property bool boost: false         // let apps go to 200 %
    readonly property var nodes: Pipewire.nodes.values
    readonly property var streams: S.appStreams(nodes, mics)
    readonly property var apps: AudioApps.groups(streams, true)
    readonly property var device: mics ? Pipewire.defaultAudioSource : Pipewire.defaultAudioSink
    readonly property var deviceList: S.devices(nodes, device, mics)
    readonly property var deviceAudio: device ? device.audio : null
    PwObjectTracker { objects: sound.visible ? sound.streams.concat(sound.deviceList) : [] }
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    function audioOf(app) { return app && app.nodes.length ? app.nodes[0].audio : null }
    function setApp(app, v) { for (const n of app.nodes) if (n.audio) n.audio.volume = S.clamp(v, boost) }
    function muteApp(app) { var m = !(audioOf(app) && audioOf(app).muted); for (const n of app.nodes) if (n.audio) n.audio.muted = m }
    property real want: -1             // the level being dragged; the device answers late
    Timer { id: settle; interval: 700; onTriggered: sound.want = -1 }
    onDeviceChanged: want = -1
    readonly property real deviceLevel: want >= 0 ? want : deviceAudio ? deviceAudio.volume : 0
    function setDevice(v) { if (deviceAudio) { want = S.clamp(v, false); settle.restart(); QsServices.VolumeOrigin.show(mics ? "source" : "sink", want, deviceAudio.muted); deviceAudio.volume = want } }
    function muteDevice() { if (deviceAudio) { QsServices.VolumeOrigin.show(mics ? "source" : "sink", deviceLevel, !deviceAudio.muted); deviceAudio.muted = !deviceAudio.muted } }
    function pick(node) { if (mics) Pipewire.preferredDefaultAudioSource = node; else Pipewire.preferredDefaultAudioSink = node }
    function nextDevice() { if (deviceList.length > 1) pick(deviceList[1]) }   // the current one is first
    function reset() { for (const n of streams) if (n.audio) { n.audio.volume = 1; n.audio.muted = false } }
    function iconOf(app) { return app.app === AudioApps.shellId ? "" : IconResolver.forAppId(app.icon || app.node) }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * sound.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * sound.u }
    component Key: NW.RaisedKey { size: 30 * sound.u; accent: sound.accent; implicitWidth: size; implicitHeight: size }
    component Pill: Rectangle {
        id: pill
        property string glyph; property string word; property bool lit: false; property bool on: true
        signal pressed()
        height: 28 * sound.u; width: row.implicitWidth + 22 * sound.u; radius: height / 2
        opacity: on ? 1 : 0.35
        color: lit ? sound.accent : (ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
        RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        Row { id: row; anchors.centerIn: parent; spacing: 5 * sound.u
            Text { text: pill.glyph; font.family: ST.ICON_FONT; font.pixelSize: 14 * sound.u; color: pill.lit ? ST.C.ink : "#adb5bd"; anchors.verticalCenter: parent.verticalCenter }
            Text { text: pill.word; color: pill.lit ? ST.C.ink : ST.C.text; font.pixelSize: ST.T.md * sound.u; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: ph; enabled: pill.on; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: pill.on; onTapped: pill.pressed() }
    }
    // an app's icon on a small raised dark tile (its own picture, or a speaker glyph)
    component AppIcon: Item {
        id: ai
        property var app: null; property real s: 28
        width: s * sound.u; height: width
        RectangularShadow { anchors.fill: parent; radius: width * 0.28; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
        Rectangle { anchors.fill: parent; radius: width * 0.28; border.width: 1; border.color: "#26ffffff"
            gradient: Gradient { GradientStop { position: 0; color: "#45464d" } GradientStop { position: 1; color: "#303137" } } }
        Image { id: img; anchors.centerIn: parent; width: parent.width * 0.68; height: width; source: ai.app ? sound.iconOf(ai.app) : ""
                sourceSize: Qt.size(width * 2, height * 2); fillMode: Image.PreserveAspectFit; asynchronous: true }
        Text { visible: img.status !== Image.Ready; anchors.centerIn: parent; text: "\u{f057e}"; color: ST.C.text; font.family: ST.ICON_FONT; font.pixelSize: parent.width * 0.55 }
    }
    component Empty: Dim { text: S.emptyText(sound.mics); font.pixelSize: ST.T.lg * sound.u }

    Loader {
        anchors.fill: parent
        sourceComponent: sound.look === "desk" ? deskLook : sound.look === "list" ? listLook : devicesLook
    }

    // ── B: where the sound goes + every app (default) ─────────────
    Component { id: devicesLook; Item {
        objectName: "soundLook-devices"
        NW.LiftCard {
            objectName: "soundDevice"
            u: sound.u; width: 260 * sound.u; height: parent.height
            Item { x: 14 * sound.u; y: 14 * sound.u; width: parent.width - 28 * sound.u; height: parent.height - 28 * sound.u
                Row { spacing: 10 * sound.u
                    NW.RaisedKey { size: 44 * sound.u; accent: sound.accent; filled: !(sound.deviceAudio && sound.deviceAudio.muted)
                                   glyph: sound.mics ? S.kindGlyph("mic") : S.kindGlyph(S.deviceKind(sound.device)); onPressed: sound.muteDevice() }
                    Column { anchors.verticalCenter: parent.verticalCenter; width: 170 * sound.u
                        T { width: parent.width; text: S.deviceName(sound.device) || "No device"; font.pixelSize: ST.T.lg * sound.u; font.weight: Font.DemiBold }
                        Dim { text: sound.mics ? "Microphone" : S.kindLine(S.deviceKind(sound.device)) } } }
                SoundSlider { objectName: "soundAll"; y: 58 * sound.u; width: parent.width; u: sound.u; accent: sound.accent
                              value: sound.deviceLevel; muted: !!(sound.deviceAudio && sound.deviceAudio.muted)
                              onMoved: v => sound.setDevice(v) }
                Dim { y: 82 * sound.u; text: (sound.mics ? "All mics  " : "All sound  ") + S.volumeText(sound.deviceLevel, !!(sound.deviceAudio && sound.deviceAudio.muted)) }
                ListView {
                    objectName: "soundDevices"
                    y: 106 * sound.u; width: parent.width; height: parent.height - y
                    clip: true; spacing: 6 * sound.u; boundsBehavior: Flickable.StopAtBounds
                    model: sound.deviceList
                    delegate: Rectangle {
                        required property var modelData
                        readonly property bool here: modelData === sound.device
                        width: ListView.view.width; height: 32 * sound.u; radius: ST.R.well * sound.u
                        color: here ? QsSingletons.IslandTint.pillHover : (dh.hovered ? "#2a2b30" : QsSingletons.IslandTint.well)
                        Text { x: 10 * sound.u; anchors.verticalCenter: parent.verticalCenter; text: sound.mics ? S.kindGlyph("mic") : S.kindGlyph(S.deviceKind(modelData))
                               font.family: ST.ICON_FONT; font.pixelSize: 16 * sound.u; color: parent.here ? sound.accent : "#adb5bd" }
                        T { x: 34 * sound.u; width: parent.width - 64 * sound.u; anchors.verticalCenter: parent.verticalCenter; text: S.deviceName(modelData) }
                        Text { visible: parent.here; anchors.right: parent.right; anchors.rightMargin: 10 * sound.u; anchors.verticalCenter: parent.verticalCenter
                               text: "\u{f012c}"; font.family: ST.ICON_FONT; font.pixelSize: 15 * sound.u; color: sound.accent }
                        HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: sound.pick(modelData) }
                    }
                }
            }
        }
        NW.LiftCard {
            objectName: "soundApps"
            u: sound.u; x: 270 * sound.u; width: parent.width - x; height: parent.height
            Item { x: 14 * sound.u; y: 12 * sound.u; width: parent.width - 28 * sound.u; height: parent.height - 24 * sound.u
                Row { spacing: 8 * sound.u
                    Pill { objectName: "soundAppsMode"; glyph: "\u{f057e}"; word: "Apps"; lit: !sound.mics; onPressed: sound.mics = false }
                    Pill { objectName: "soundMicsMode"; glyph: "\u{f036c}"; word: "Mics"; lit: sound.mics; onPressed: sound.mics = true } }
                Row { anchors.right: parent.right; spacing: 8 * sound.u
                    Pill { objectName: "soundBoost"; glyph: "\u{f075d}"; word: sound.boost ? "200%" : "100%"; lit: sound.boost; onPressed: sound.boost = !sound.boost }
                    Pill { glyph: "\u{f0450}"; word: "Reset"; on: sound.streams.length > 0; onPressed: sound.reset() } }
                ListView {
                    id: appList
                    objectName: "soundAppList"
                    y: 40 * sound.u; width: parent.width; height: parent.height - y
                    clip: true; spacing: 4 * sound.u; boundsBehavior: Flickable.StopAtBounds
                    model: sound.apps
                    delegate: Item {
                        required property var modelData
                        readonly property var audio: sound.audioOf(modelData)
                        readonly property bool muted: !!(audio && audio.muted)
                        width: appList.width; height: 38 * sound.u
                        AppIcon { app: modelData; anchors.verticalCenter: parent.verticalCenter }
                        T { x: 38 * sound.u; width: 104 * sound.u; anchors.verticalCenter: parent.verticalCenter; text: S.appName(modelData); font.weight: Font.DemiBold; color: parent.muted ? ST.C.textDim : ST.C.text }
                        SoundSlider { x: 150 * sound.u; width: parent.width - x - 90 * sound.u; anchors.verticalCenter: parent.verticalCenter; u: sound.u; accent: sound.accent
                                      to: S.maxVolume(sound.boost); value: parent.audio ? parent.audio.volume : 0; muted: parent.muted
                                      onMoved: v => sound.setApp(modelData, v) }
                        T { anchors.right: parent.right; anchors.rightMargin: 40 * sound.u; anchors.verticalCenter: parent.verticalCenter; text: S.percent(parent.audio ? parent.audio.volume : 0) + "%" }
                        Key { anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; size: 28 * sound.u; filled: parent.muted
                              glyph: S.volumeGlyph(parent.audio ? parent.audio.volume : 0, parent.muted, sound.mics); onPressed: sound.muteApp(modelData) }
                    }
                    Empty { anchors.centerIn: parent; visible: appList.count === 0 }
                }
            }
        }
    } }

    // ── A: a mixing desk ──────────────────────────────────────────
    Component { id: deskLook; Item {
        objectName: "soundLook-desk"
        ListView {
            id: desk
            objectName: "soundDesk"
            anchors.fill: parent
            orientation: ListView.Horizontal; spacing: 10 * sound.u
            clip: true; boundsBehavior: Flickable.StopAtBounds
            header: Item {
                width: 130 * sound.u; height: desk.height
                NW.LiftCard {
                    u: sound.u; width: 120 * sound.u; height: parent.height
                    Dim { x: 12 * sound.u; y: 12 * sound.u; text: sound.mics ? "All mics" : "All sound" }
                    NW.RaisedKey { anchors.right: parent.right; anchors.rightMargin: 8 * sound.u; y: 8 * sound.u; size: 22 * sound.u; filled: sound.mics; accent: sound.accent
                                   glyph: "\u{f036c}"; onPressed: sound.mics = !sound.mics }
                    SoundSlider { vertical: true; anchors.horizontalCenter: parent.horizontalCenter; y: 38 * sound.u; height: 130 * sound.u; u: sound.u; accent: sound.accent
                                  value: sound.deviceLevel; muted: !!(sound.deviceAudio && sound.deviceAudio.muted); onMoved: v => sound.setDevice(v) }
                    T { anchors.horizontalCenter: parent.horizontalCenter; y: 180 * sound.u; font.pixelSize: ST.T.xl * sound.u; font.weight: Font.DemiBold
                        text: S.volumeText(sound.deviceLevel, !!(sound.deviceAudio && sound.deviceAudio.muted)) }
                    Pill { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * sound.u
                           glyph: sound.mics ? S.kindGlyph("mic") : S.kindGlyph(S.deviceKind(sound.device)); word: S.deviceName(sound.device).split(" ")[0] || "None"; lit: true
                           onPressed: sound.nextDevice() }
                }
            }
            model: sound.apps
            delegate: NW.LiftCard {
                required property var modelData
                readonly property var audio: sound.audioOf(modelData)
                readonly property bool muted: !!(audio && audio.muted)
                u: sound.u; width: 98 * sound.u; height: desk.height
                AppIcon { app: modelData; s: 32; anchors.horizontalCenter: parent.horizontalCenter; y: 12 * sound.u }
                SoundSlider { vertical: true; anchors.horizontalCenter: parent.horizontalCenter; y: 54 * sound.u; height: 114 * sound.u; u: sound.u; accent: sound.accent
                              to: S.maxVolume(sound.boost); value: parent.audio ? parent.audio.volume : 0; muted: parent.muted; onMoved: v => sound.setApp(modelData, v) }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 178 * sound.u; font.weight: Font.DemiBold; color: parent.muted ? ST.C.textDim : ST.C.text
                    text: S.volumeText(parent.audio ? parent.audio.volume : 0, parent.muted) }
                Dim { anchors.horizontalCenter: parent.horizontalCenter; y: 196 * sound.u; width: parent.width - 12 * sound.u; horizontalAlignment: Text.AlignHCenter; text: S.appName(modelData); font.pixelSize: ST.T.xs * sound.u }
                Key { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * sound.u; filled: parent.muted
                      glyph: S.volumeGlyph(parent.audio ? parent.audio.volume : 0, parent.muted, sound.mics); onPressed: sound.muteApp(modelData) }
            }
            footer: Item {
                width: desk.count === 0 ? 300 * sound.u : 0; height: desk.height
                Empty { anchors.centerIn: parent; visible: desk.count === 0 }
            }
            WheelHandler { acceptedDevices: PointerDevice.TouchPad
                onWheel: e => { desk.contentX = Math.max(desk.originX, Math.min(desk.originX + desk.contentWidth - desk.width, desk.contentX - e.angleDelta.x)) } }
        }
    } }

    // ── C: app rows that fill like bars + four tiles ──────────────
    Component { id: listLook; Item {
        objectName: "soundLook-list"
        NW.LiftCard {
            u: sound.u; width: 460 * sound.u; height: parent.height
            ListView {
                id: rows
                objectName: "soundRows"
                anchors.fill: parent; anchors.margins: 12 * sound.u
                clip: true; spacing: 6 * sound.u; boundsBehavior: Flickable.StopAtBounds
                model: sound.apps
                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    readonly property var audio: sound.audioOf(modelData)
                    readonly property bool muted: !!(audio && audio.muted)
                    readonly property real level: audio ? Math.min(1, audio.volume / S.maxVolume(sound.boost)) : 0
                    width: rows.width; height: 42 * sound.u; radius: 14 * sound.u; color: QsSingletons.IslandTint.well
                    Rectangle { width: parent.width * rowItem.level; height: parent.height; radius: parent.radius
                                color: rowItem.muted ? "#26ffffff" : Qt.rgba(sound.accent.r, sound.accent.g, sound.accent.b, 0.3) }
                    MouseArea {   // the whole row is the slider
                        anchors.fill: parent; anchors.rightMargin: 40 * sound.u
                        cursorShape: Qt.SizeHorCursor; preventStealing: true
                        function at(m) { sound.setApp(rowItem.modelData, Math.max(0, Math.min(1, m.x / rowItem.width)) * S.maxVolume(sound.boost)) }
                        onPressed: m => { ShelfState.interaction(true); at(m) }
                        onPositionChanged: m => { if (pressed) at(m) }
                        onReleased: ShelfState.interaction(false)
                        onCanceled: ShelfState.interaction(false)
                    }
                    AppIcon { app: rowItem.modelData; s: 26; x: 8 * sound.u; anchors.verticalCenter: parent.verticalCenter }
                    T { x: 44 * sound.u; width: parent.width - 150 * sound.u; anchors.verticalCenter: parent.verticalCenter; text: S.appName(rowItem.modelData); font.weight: Font.DemiBold
                        color: rowItem.muted ? ST.C.textDim : ST.C.text }
                    T { anchors.right: parent.right; anchors.rightMargin: 44 * sound.u; anchors.verticalCenter: parent.verticalCenter
                        text: S.volumeText(rowItem.audio ? rowItem.audio.volume : 0, rowItem.muted) }
                    Key { anchors.right: parent.right; anchors.rightMargin: 8 * sound.u; anchors.verticalCenter: parent.verticalCenter; size: 28 * sound.u; filled: rowItem.muted
                          glyph: S.volumeGlyph(rowItem.audio ? rowItem.audio.volume : 0, rowItem.muted, sound.mics); onPressed: sound.muteApp(rowItem.modelData) }
                }
                Empty { anchors.centerIn: parent; visible: rows.count === 0 }
            }
        }
        readonly property var tiles: [
            { key: "output", glyph: S.kindGlyph(S.deviceKind(Pipewire.defaultAudioSink)), title: "Output", big: S.deviceName(Pipewire.defaultAudioSink) || "None",
              line: S.devices(sound.nodes, Pipewire.defaultAudioSink, false).length > 1 ? "Tap to switch" : S.kindLine(S.deviceKind(Pipewire.defaultAudioSink)) },
            { key: "mic", glyph: S.kindGlyph("mic"), title: "Microphone", big: S.deviceName(Pipewire.defaultAudioSource) || "None",
              line: sound.mics ? "Showing apps using it" : S.appStreams(sound.nodes, true).length + " listening · tap to show" },
            { key: "boost", glyph: "\u{f075d}", title: "Boost", big: sound.boost ? "On" : "Off", line: "Let apps go to 200%" },
            { key: "reset", glyph: "\u{f0450}", title: "Reset", big: "All to 100%", line: "Unmute everything" }
        ]
        Repeater {
            model: parent.tiles
            NW.LiftCard {
                required property var modelData; required property int index
                objectName: "soundTile-" + modelData.key
                u: sound.u
                x: (470 + (index % 2) * 148) * sound.u; y: Math.floor(index / 2) * 133 * sound.u
                width: 138 * sound.u; height: 123 * sound.u
                Rectangle { visible: (modelData.key === "boost" && sound.boost) || (modelData.key === "mic" && sound.mics); anchors.fill: parent; radius: ST.R.card * sound.u
                            color: "transparent"; border.width: 2; border.color: sound.accent }
                Row { x: 12 * sound.u; y: 12 * sound.u; spacing: 6 * sound.u
                    Text { text: modelData.glyph; font.family: ST.ICON_FONT; font.pixelSize: 15 * sound.u; color: sound.accent }
                    Dim { text: modelData.title } }
                T { x: 12 * sound.u; y: 36 * sound.u; width: parent.width - 24 * sound.u; text: modelData.big; font.pixelSize: ST.T.xl * sound.u; font.weight: Font.DemiBold
                    wrapMode: Text.Wrap; maximumLineCount: 2 }
                Dim { x: 12 * sound.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * sound.u; width: parent.width - 24 * sound.u; text: modelData.line
                      font.pixelSize: ST.T.xs * sound.u; wrapMode: Text.Wrap; maximumLineCount: 2 }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: {
                    if (modelData.key === "output") { var l = S.devices(sound.nodes, Pipewire.defaultAudioSink, false); if (l.length > 1) Pipewire.preferredDefaultAudioSink = l[1] }
                    else if (modelData.key === "mic") sound.mics = !sound.mics
                    else if (modelData.key === "boost") sound.boost = !sound.boost
                    else sound.reset()
                } }
            }
        }
    } }
}
