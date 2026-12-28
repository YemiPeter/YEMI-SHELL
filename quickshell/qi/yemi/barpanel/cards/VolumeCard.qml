// YEMI-Shell: the Volume card of the bar's controls (owner's pick: the wave; docs/BAR.md): bars up to the volume that bounce, the
// slider, and below it where the sound goes, and mute.
import QtQuick
import Quickshell.Widgets
import "../../../../singletons" as QsSingletons
import "../../notchsound/notchsound.js" as S
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var lk: QsSingletons.Look
    readonly property var outs: P.fewOuts(model.outs, model.out, 5)
    width: P.INNER; spacing: P.GAP

    Part {
        from: c.from; moving: c.moving
        ClippingRectangle {
            width: c.width; height: 190; radius: 20; color: "transparent"
            Fill { anchors.fill: parent; from: Qt.tint(c.lk.cardTop, Qt.rgba(c.lk.accent.r, c.lk.accent.g, c.lk.accent.b, 0.14)); to: c.lk.track }
            Pictures.Bars { x: 18; y: 58; width: parent.width - 36; height: 78; bars: P.bars(40); level: c.model.volume; quiet: c.model.muted; t: c.t }
            Word { objectName: "volumeBig"; x: 18; y: 10; size: 38; text: c.model.muted ? "Muted" : Math.round(c.model.volume * 100) + "%"; style: Text.Raised; styleColor: c.lk.track }
            Word { objectName: "outName"; x: 18; y: 57; width: parent.width - 36; text: c.model.outName; style: Text.Raised; styleColor: c.lk.track }
            RoundSlider { objectName: "volumeSlider"; x: 18; y: parent.height - 40; width: parent.width - 36; label: "Volume"; c0: c.lk.accentPale; c1: c.lk.accent; value: c.model.volume; onMoved: v => c.model.setVolume(v) }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Grid {
            columns: 3; spacing: 8
            Repeater { model: c.outs
                Pick { required property var modelData; objectName: "out-" + modelData.name; width: (c.width - 16) / 3; moving: c.moving; name: S.deviceName(modelData); icon: P.outKind(S.deviceKind(modelData))
                       checked: modelData === c.model.out; onTapped: c.model.pickOut(modelData) } }
            Pick { objectName: "muteKey"; width: (c.width - 16) / 3; moving: c.moving; name: c.model.muted ? "Sound off" : "Mute"; icon: "mute"; checked: c.model.muted; tone: P.COFFEE; ink: "#111111"; onTapped: c.model.setSound(c.model.muted) }
        }
    }
}
