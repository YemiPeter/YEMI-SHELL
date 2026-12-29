pragma Singleton
// YEMI-Shell: what the bar's controls button says when something changes (owner, 2026-12-28; docs/BAR.md): "TWS connected 80%", "Wi-Fi off",
// "Charging 64%", "Battery low 10%". One list for every screen's bar; `now` is what is being said, null for nothing. On the Mac style
// the island leaves these to the bar: it asks quiet(). The words and the order: qi/yemi/bar/speak.js.
//   qs ipc call btEvents fake connect "TWS" audio-headset 0.8 ""      (pretend; also netEvents and powerAlerts)
import QtQuick
import Quickshell
import "../singletons" as QsSingletons
import "../qi/yemi/bar/speak.js" as S

Singleton {
    id: root
    readonly property bool talks: QsSingletons.Flags.barStyle === "mac" && QsSingletons.Flags.barControls
    property var bars: ({})                   // the screens whose bar can be read: "seen", or "behind" the open island or the overview
    readonly property bool seen: Object.keys(bars).length > 0
    readonly property bool waits: seen && !Object.values(bars).includes("seen")
    property var list: []
    readonly property var held: PowerAlerts.critical ? S.empty(PowerAlerts.pct) : null
    readonly property var first: !talks ? null : list.length ? list[0] : held
    readonly property var now: first && S.shows(first, BarControls.controls) ? first : null
    property bool settled: false              // the first seconds after a start are no news
    property int startMs: 5000
    property int lifeMs: 14000

    function quiet(kind) { return S.quiet(kind, QsSingletons.Flags.barStyle, QsSingletons.Flags.barControls, root.seen) }
    function bar(screen, sight) { const b = Object.assign({}, root.bars); if (screen && sight) b[screen] = sight; else delete b[screen]; root.bars = b }
    function say(item) {
        if (!item || !root.talks || !S.shows(item, BarControls.controls)) return;
        const first = root.list[0];
        root.list = S.add(root.list, item);
        if (root.list[0] !== first) life.restart();
    }
    function next() { root.list = root.list.slice(1); if (root.list.length) life.restart() }
    // It went by often enough on a bar, or it was pressed: it has been seen. 5 % comes back after a minute, as on the island. What
    // is important and could not be read, behind the open island, goes by again.
    function over(item) { if (item && item === root.first && !(root.waits && S.urgent(item))) root.done() }
    function done() { if (root.list.length) root.next(); else if (PowerAlerts.critical) PowerAlerts.hideAwhile() }
    onTalksChanged: if (!talks) { list = []; life.stop() }

    Timer { interval: root.startMs; running: true; onTriggered: root.settled = true }
    // where no bar draws it (hidden, another workspace) nobody says that it is over
    Timer { id: life; interval: root.lifeMs; onTriggered: if (root.waits && root.list.length && S.urgent(root.list[0])) restart(); else root.next() }

    Connections { target: BtEvents; function onChanged(on) { root.say(S.device(BtEvents.last, on)) } }
    Connections {
        target: NetEvents
        function onChanged() { root.say(S.network(NetEvents.last, Network.wifiEnabled || NetEvents.faking)) }
    }
    Connections {
        target: PowerAlerts
        function onPlugChanged(plugged) { root.say(S.charger(plugged ? "plugged" : "unplugged", PowerAlerts.pct)) }
        function onFullyCharged() { root.say(S.charger("full", 100)) }
        function onWarn(step) { if (step === 5) root.list = []; else root.say(S.low(step, PowerAlerts.pct)) }
    }
    Connections { target: Network; enabled: root.settled; function onWifiEnabledChanged() { root.say(S.radio("wifi", Network.wifiEnabled)) } }
    Connections { target: BtEvents.adapter; enabled: root.settled; function onEnabledChanged() { root.say(S.radio("bluetooth", BtEvents.adapter.enabled)) } }
}
