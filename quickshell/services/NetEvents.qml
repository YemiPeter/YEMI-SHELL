pragma Singleton
// YEMI-Shell: network events for the island's Wi-Fi strip (owner, 2026-12-24). Rosa's network watch calls
// moved() when the network name changes (joined, switched, lost, cable) and vpn() for the VPN; this adds what
// rosa never knew: whether the internet really gets through (NetworkManager's check: no internet, or a
// sign-in page), a weak signal (once per network), the band, and a metered link (phone hotspot / mobile
// data). `last` is the event the strip shows; `holding` keeps "no internet" / "sign in" on the island until
// it is fixed. Reads scripts/net-probe.py: every 20 s while connected (the internet check every minute),
// and just after a change. Logic in qi/yemi/notchwifi/notchwifi.js.
//   qs ipc call netEvents fake connected "Linux For Me" "" 85 "2.4 GHz" 0      (pretend, for checks;
//   kinds: connected switched disconnected cable noInternet portal weak vpnOn vpnOff; last arg: metered)
//   qs ipc call netEvents real
import QtQuick
import Quickshell
import Quickshell.Io
import "../qi/yemi/notchwifi/notchwifi.js" as W

Singleton {
    id: root
    property var last: null          // {kind, name, from, signal, band, metered, speed}
    property bool holding: false     // no internet / sign-in, until fixed
    property var probe: ({ connectivity: "unknown", wifi: null, metered: false, wired: null })
    property bool weakWarned: false
    property bool faking: false
    signal changed()

    readonly property bool online: !!probe.wifi || !!probe.wired

    function emit(ev) {
        root.last = ev;
        root.holding = W.holds(ev.kind);
        root.changed();
    }

    function wifiEvent(kind, name, from) {
        const w = root.probe.wifi;
        return { kind: kind, name: name || (w ? w.ssid : ""), from: from || "", signal: w ? w.signal : 0,
                 band: w ? w.band : "", metered: root.probe.metered, speed: -1 };
    }

    // rosa's network watch: the name before and after (now "" = no network), and a cable
    function moved(now, was, wired, wiredName) {
        if (root.faking) return;
        const kind = W.moveKind(now, was, wired);
        if (kind === "") return;
        root.weakWarned = false;
        root.emit(kind === "cable" ? { kind: "cable", name: wiredName || "", speed: root.probe.wired ? root.probe.wired.speed : -1 }
                                   : root.wifiEvent(kind, kind === "disconnected" ? was : now, kind === "switched" ? was : ""));
        settle.restart();   // read the band, signal and the internet check once it has settled
    }

    function vpn(up, iface) {
        if (root.faking) return;
        root.emit({ kind: up ? "vpnOn" : "vpnOff", name: iface || "" });
    }

    // a reading: update the shown event's details, then the internet check and a weak signal
    function take(p) {
        const was = root.probe;
        root.probe = p;
        if (root.faking) return;
        if (root.last && (root.last.kind === "connected" || root.last.kind === "switched") && p.wifi) {
            const ev = Object.assign({}, root.last, { signal: p.wifi.signal, band: p.wifi.band, metered: p.metered });
            root.last = ev;
        }
        if (root.last && root.last.kind === "cable" && p.wired)
            root.last = Object.assign({}, root.last, { speed: p.wired.speed });
        if (!root.online) { if (root.holding) root.holding = false; return; }
        const reach = W.reachKind(p.connectivity);
        if (reach !== "" && !(root.holding && root.last && root.last.kind === reach)) {
            root.emit(root.wifiEvent(reach, "", ""));
        } else if (reach === "" && root.holding && p.connectivity === "full") {
            root.emit(root.wifiEvent("connected", "", ""));   // back online
        }
        if (p.wifi) {
            if (W.weakReset(p.wifi.signal)) root.weakWarned = false;
            else if (!root.holding && W.weakNow(p.wifi.signal, root.weakWarned)) { root.weakWarned = true; root.emit(root.wifiEvent("weak", "", "")) }
        }
    }

    property int ticks: 0
    Process {
        id: reader
        property bool check: false
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/net-probe.py"].concat(check ? ["--check"] : [])
        stdout: StdioCollector { id: readerOut; onStreamFinished: { try { root.take(JSON.parse(readerOut.text)) } catch (e) {} } }
    }
    function read(check) { if (reader.running) return; reader.check = check; reader.running = true }
    Timer { id: settle; interval: 2500; onTriggered: root.read(true) }
    Timer {
        interval: 20000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: { root.ticks++; if (root.online || root.ticks === 1) root.read(root.ticks % 3 === 0) }
    }

    // pretend (for checks)
    function fake(kind, name, from, signal, band, metered) {
        root.faking = true;
        root.emit({ kind: kind, name: name, from: from, signal: signal, band: band, metered: !!metered,
                    speed: kind === "cable" ? 1000 : -1 });
    }
    function real() { root.faking = false; root.holding = false; root.last = null; root.read(true) }

    IpcHandler {
        target: "netEvents"
        function fake(kind: string, name: string, from: string, signal: int, band: string, metered: int): void {
            root.fake(kind, name, from, signal, band, metered) }
        function real(): void { root.real() }
        function state(): string { return JSON.stringify({ last: root.last, holding: root.holding, probe: root.probe }) }
    }
}
