pragma Singleton
// YEMI-Shell bridge for rosa's Cava. Theirs started its own cava process while the island showed
// music; this subscribes to the shell's one cava (services/CavaService, 50 bars, 0-1000) and folds
// its frames into rosa's 12 bars (0-1), with rosa's easing. Same interface: bars, levels, smooth,
// active, hold(), release().
import QtQuick
import Quickshell
import qs.qi.rosa.services
import "../../../services" as QsServices
import "CavaBars.js" as Bars

Singleton {
    id: root

    readonly property int bars: 12
    readonly property real follow: 0.42
    property var levels: root.zeros()
    property var smooth: root.zeros()
    function zeros() { return Bars.zeros(root.bars) }

    property int watchers: 0
    function hold()    { root.watchers++ }
    function release() { root.watchers = Math.max(0, root.watchers - 1) }

    readonly property bool active: Media.has && Media.playing && root.watchers > 0 && !Stage.gaming
    property bool subscribed: false
    onActiveChanged: {
        if (active && !subscribed) { QsServices.CavaService.subscribe(); subscribed = true }
        else if (!active && subscribed) { QsServices.CavaService.unsubscribe(); subscribed = false }
        if (!active) { levels = zeros(); smooth = zeros() }
    }
    Component.onDestruction: if (subscribed) QsServices.CavaService.unsubscribe()

    Connections {
        target: root.active ? QsServices.CavaService : null
        function onPointsChanged() {
            const out = Bars.fold(QsServices.CavaService.points, root.bars, 1000)
            root.levels = out
            root.smooth = Bars.ease(root.smooth, out, root.follow)
        }
    }
}
