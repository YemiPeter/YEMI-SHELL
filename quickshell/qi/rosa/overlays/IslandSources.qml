// From Quickintosh (GPL-3.0-or-later), rosa/overlays/IslandSources.qml @ assembled; see qi/NOTICE.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import qs.qi.services as NativeCapture
import "../design"
import "../reusables"
import qs.qi.rosa.services
import qs.services as QsSvc
import "../../yemi/notchevents" as NotchEventsMem
import "../../yemi/notchevents/notchevents.js" as NotchEventsJs
import "../../../singletons" as QsSingletons
import "../../yemi/notchdesk/desk.js" as NotchDeskJs

Scope {
    id: src

    required property var hub

    Connections {
        target: Feedback
        function onPulseChanged() {
            src.hub.flash("osd", Feedback.icon !== "" ? Feedback.icon : "󰕾",
                          Feedback.label !== "" ? Feedback.label
                                                : Feedback.percent(Feedback.value),
                          Feedback.showBar && !Feedback.flat
                              ? Feedback.value : -1);
        }
    }

    property string lastLayout: ""
    Connections {
        target: Keyboard
        function onCapsChanged() {
            src.hub.flash("caps", Keyboard.caps ? "󰪛" : "󰬶",
                          Keyboard.caps ? "Caps Lock" : "Caps off", -1, true);
        }
    }

    Connections {
        target: Keyboard
        function onCodeChanged() {
            const was = src.lastLayout;
            src.lastLayout = Keyboard.code;
            if (was === "")
                return;
            src.hub.flash("keys", "󰌌", Keyboard.code.toUpperCase(), -1);
        }
    }

    // YEMI-Shell: events: later, updates
    Connections {
        target: NotchEventsMem.EventMemory
        function onDue(entry) { src.hub.arrive({ app: entry.app || "", summary: entry.summary || "", body: entry.body || "",
                                                 image: entry.image || "", icon: entry.icon || "", critical: false, live: null }); }
        function onUpdatesReady(count) { src.hub.flash("updates", "", NotchEventsJs.updatesText(count), -1, true); }
    }
    // YEMI-Shell: events: away
    Connections {
        target: NotchEventsMem.EventMemory
        function onBack(total) { src.hub.flash("away", "", NotchEventsJs.awayText(total), -1, true); }
    }

    property int lastDesk: -1
    property string lastName: "" // YEMI-Shell: notch desk
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const w = Hyprland.focusedWorkspace;
            if (!w)
                return;
            const was = src.lastDesk;
            const from = src.lastName, to = NotchDeskJs.label(w.id, w.name);
            src.lastDesk = w.id;
            src.lastName = to;
            if (was < 0 || was === w.id)
                return;
            if (!IslandConfig.s("enabled") || !IslandConfig.on("desk"))
                return;
            src.hub.deskTurned(from, to, w.id > was ? 1 : -1);
        }
    }

    property string lastSink: ""

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            const s = Pipewire.defaultAudioSink;
            const name = s ? s.name : "";
            const was = src.lastSink;
            src.lastSink = name;
            if (was === "" || name === "" || name === was)
                return;
            const label = s.description || s.nickname || s.name;
            const n = (s.name + " " + label).toLowerCase();
            const glyph = /blue|headphone|headset|наушн/.test(n) ? "󰋋"
                        : /hdmi|displayport/.test(n) ? "󰡁" : "󰓃";
            src.hub.flash("route", glyph, label, -1);
        }
    }

    Component.onCompleted: {
        clipPrime.restart();
        if (src.printWatch)
            Printing.watch();
        const s = Pipewire.defaultAudioSink;
        src.lastSink = s ? s.name : "";
    }

    Binding {
        target: Privacy
        property: "watching"
        value: IslandConfig.s("enabled") && IslandConfig.s("privacy")
    }

    Connections {
        target: Dnd
        function onActiveChanged() {
            src.hub.flash("focus", Dnd.active ? "󰂛" : "󰂚",
                          I18n.t(Dnd.active ? "isle.focus.on" : "isle.focus.off"), -1);
        }
    }

    function appIcon(entry, live) {
        if (entry && entry.icon)
            return entry.icon;
        const de = live && live.desktopEntry
            ? DesktopEntries.byId(live.desktopEntry) : null;
        const app = entry ? entry.app : "";
        const guess = de || DesktopEntries.heuristicLookup(app) || src.entryByName(app);
        return guess && guess.icon ? guess.icon : "";
    }

    function entryByName(app) {
        const key = (app || "").toLowerCase().trim();
        const first = key.split(/\s+/)[0] || "";
        if (first.length < 3)
            return null;
        const list = DesktopEntries.applications.values;
        let loose = null;
        for (let i = 0; i < list.length; i++) {
            const e = list[i];
            const nm = (e.name || "").toLowerCase();
            if (nm === key)
                return e;
            if (!loose && (nm === first || (e.id || "").toLowerCase().includes(first)))
                loose = e;
        }
        return loose;
    }

    Connections {
        target: NotifHistory
        function onAdded(entry) {
            const live = NotifHistory.live;
            const e = {
                app: entry && entry.app ? entry.app : "",
                summary: entry && entry.summary ? entry.summary : "",
                body: entry && entry.body ? entry.body : "",
                image: entry && entry.image ? entry.image : "",
                icon: src.appIcon(entry, live),
                critical: entry && entry.critical === true,
                live: live
            };
            if (IslandConfig.on("call") && src.isCall(e, live)) {
                src.hub.startCall({ name: e.summary, app: e.app, image: e.image,
                                    icon: e.icon, live: live });
                return;
            }
            src.hub.arrive(e);
        }
    }

    function isCall(e, live) {
        const hints = live && live.hints ? live.hints : null;
        const cat = hints && hints.category ? String(hints.category) : "";
        if (/^(call|x-.*call)/i.test(cat) && !/ended|unanswered/i.test(cat))
            return true;
        const t = e.summary + " " + e.body;
        return /(incoming|входящ\S*)\s+(\S+\s+)?(call|звонок|вызов)|calling you|звонит вам/i.test(t);
    }

    // YEMI-Shell: bt: a device connecting or leaving comes from BtEvents (it knows which one)
    Connections {
        target: QsSvc.BtEvents
        function onChanged(on) {
            src.hub.btOn = on;
            if (QsSvc.BarSpeech.quiet("bt")) return; // YEMI-Shell: the bar says it
            const d = QsSvc.BtEvents.last;
            src.hub.flash("bt", "", d ? d.name : "", -1, true);
        }
    }

    function periFlash() {
        src.hub.flash("peri", Peripherals.glyph,
                      (Peripherals.model !== "" ? Peripherals.model + "  " : "")
                      + Peripherals.percent + "%",
                      Peripherals.percent / 100);
    }

    Connections {
        target: Peripherals
        function onLowChanged() { if (Peripherals.low) src.periFlash(); }
        function onCriticalChanged() { if (Peripherals.critical) src.periFlash(); }
    }

    // YEMI-Shell: power: plugging in, unplugging, full and the low warnings come from PowerAlerts
    Connections {
        target: QsSvc.PowerAlerts
        function onPlugChanged(plugged) {
            const pw = QsSvc.PowerAlerts; // YEMI-Shell: flip; YEMI-Shell: battery picks: what shows is picked in Settings; the bar says it as well
            if (!(plugged ? QsSingletons.Flags.batteryOnPlug : QsSingletons.Flags.batteryOnUnplug)) return;
            if (!plugged && pw.low) return; // the low battery message comes in its place
            src.hub.flash("power", "", pw.pct + "%", pw.pct / 100, true);
        }
        function onFullyCharged() {
            if (!QsSingletons.Flags.batteryOnFull) return;
            const pw = QsSvc.PowerAlerts;
            src.hub.flash("power", "", pw.pct + "%", 1, true);
        }
        function onWarn(step) {
            const pw = QsSvc.PowerAlerts;
            src.hub.flash("low", "", pw.pct + "%", pw.pct / 100, true);
        }
    }

    WeatherHold {
        active: IslandConfig.s("enabled") && IslandConfig.on("weather")
    }

    property string toldSky: ""

    Connections {
        target: Weather
        function onSoonKindChanged() { src.skyMoved(); }
        function onSoonAtChanged() { src.skyMoved(); }
    }

    function skyMoved() {
        if (Weather.soonKind === "") {
            src.toldSky = "";
            return;
        }
        const key = Weather.soonKind + "@" + Math.round(Weather.soonAt / 3600000);
        if (key === src.toldSky)
            return;
        src.toldSky = key;
        src.hub.sky(Weather.soonKind, Weather.soonAt, Weather.soonChance);
    }

    property string lastSsid: ""

    Connections {
        target: Network
        function onSsidChanged() { src.netMoved(); }
        function onConnectedChanged() { src.netMoved(); }
        function onWiredChanged() { src.netMoved(); }
        function onWiredNameChanged() { src.netMoved(); }
    }

    // YEMI-Shell: net: the change goes to NetEvents (it adds the internet check, signal, band...);
    // the island shows its strip whenever NetEvents speaks
    function netMoved() {
        const now = Network.wired ? "\u0001" + Network.wiredName
                  : Network.connected ? Network.ssid : "";
        if (now === src.lastSsid)
            return;
        const was = src.lastSsid;
        src.lastSsid = now;
        if (!Network.primed)
            return;
        QsSvc.NetEvents.moved(Network.wired ? "" : now, was.charAt(0) === "\u0001" ? "" : was,
                              Network.wired, Network.wiredName);
    }
    Connections {
        target: QsSvc.NetEvents
        function onChanged() {
            if (QsSvc.BarSpeech.quiet("net")) return; // YEMI-Shell: the bar says it
            const e = QsSvc.NetEvents.last;
            src.hub.flash("net", "", e ? e.name : "", -1, true);
        }
    }

    property int lastVpn: -1

    Connections {
        target: Vpn
        function onUpChanged() {
            const was = src.lastVpn;
            src.lastVpn = Vpn.up ? 1 : 0;
            if (was < 0)
                return;
            QsSvc.NetEvents.vpn(Vpn.up, Vpn.iface); // YEMI-Shell: net: the VPN in the Wi-Fi strip
        }
    }

    property int lastJobs: -1

    Connections {
        target: Printing
        function onJobsChanged() {
            const n = Printing.jobs.length;
            const was = src.lastJobs;
            src.lastJobs = n;
            if (was < 0)
                return;
            if (n > was)
                src.hub.flash("print", "󰐪", I18n.t("isle.print.sent"), -1);
            else if (n === 0 && was > 0) {
                src.hub.flash("print", "󰸞", I18n.t("isle.print.done"), -1);
                src.hub.sparked();
            }
        }
    }

    readonly property bool printWatch:
        IslandConfig.s("enabled") && IslandConfig.on("print")

    onPrintWatchChanged: {
        if (src.printWatch)
            Printing.watch();
        else
            Printing.unwatch();
    }

    Component.onDestruction: if (src.printWatch) Printing.unwatch()

    property string clipSig: ""
    property real clipAt: 0
    property bool clipPrimed: false

    readonly property bool clipOn: IslandConfig.s("enabled") && IslandConfig.on("clip")

    Connections {
        target: Islandd
        enabled: src.clipOn
        function onClip(line) { src.clipLine(line) }
    }

    Process {
        id: clipWatch
        running: src.clipOn
        command: ["setpriv", "--pdeathsig", "TERM", "wl-paste", "--watch",
                  (Quickshell.shellDir + "/qi") + "/rosa/helpers/clipboard/island-clip.sh"]
        onRunningChanged: {
            if (clipWatch.running) {
                src.clipPrimed = false;
                clipPrime.restart();
            }
        }
        stdout: SplitParser {
            onRead: (line) => src.clipLine(line)
        }
    }

    Timer { id: clipPrime; interval: 1500; onTriggered: src.clipPrimed = true }

    function clipLine(line) {
        const f = line.split("\t");
        const sig = f[1] || "";
        const now = Date.now();
        if (!src.clipPrimed) {
            src.clipSig = sig;
            src.clipAt = now;
            return;
        }
        if (sig === src.clipSig && now - src.clipAt < 5000)
            return;
        src.clipSig = sig;
        src.clipAt = now;
        if (NativeCapture.CaptureState.busy || now < NativeCapture.CaptureState.quietClipboardUntil) return;
        switch (f[0]) {
        case "txt":
            src.hub.clipImage = "";
            src.hub.flash("clip", "󰅌",
                          f.slice(2).join(" ").replace(/\uFFFD+$/, "").trim(), -1);
            break;
        case "img":
            if (now - src.hub.shotAt < 6000)
                return;
            src.hub.clipImage = "file://" + (f[2] || "");
            src.hub.flash("clip", "󰋩", I18n.t("isle.clip.image"), -1);
            break;
        case "files": {
            const n = parseInt(f[2]) || 1;
            src.hub.clipImage = "";
            src.hub.flash("clip", "󰈔", (f[3] || I18n.t("isle.clip.files"))
                                       + (n > 1 ? "  +" + (n - 1) : ""), -1);
            break;
        }
        case "secret":
            src.hub.clipImage = "";
            src.hub.flash("clip", "󰌾", I18n.t("isle.clip.secret"), -1);
            break;
        }
    }
}
