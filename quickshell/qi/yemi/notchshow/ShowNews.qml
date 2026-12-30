// YEMI-Shell: three things nobody told the island before: a USB stick, a second screen, a recording that was saved. It raises them on the hub
// (rosa's Island.qml) like every other message and keeps what they are about for ShowFeed.qml.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.rosa.services
import "show.js" as S

Scope {
    id: news
    required property var hub
    property var usb: null                    // { dev, name, size, used, mount, gone }
    property var screen: null                 // { id, name, w, h, port }
    property var recorded: null               // { path, size, secs }

    // ── USB sticks ── scripts/usb-sticks.py says the list now and whenever it changes
    property var sticks: null
    function plugged(list) {
        const before = sticks; sticks = list;
        if (before === null) return;          // what was there when the shell started is no news
        const fresh = list.filter(s => !before.some(b => b.dev === s.dev))[0], now = usb ? list.filter(s => s.dev === usb.dev)[0] : null;
        if (fresh) { usb = fresh; hub.flash("usb", "", fresh.name, -1, true) } else if (now && !usb.gone) usb = now;
    }
    Process { id: watch; running: true; command: ["python3", Quickshell.shellPath("scripts/usb-sticks.py"), "watch"]
        stdout: SplitParser { onRead: line => { try { news.plugged(JSON.parse(line)) } catch (e) {} } }
        onExited: again.restart() }
    Timer { id: again; interval: 30000; onTriggered: watch.running = true }
    function eject() { if (usb && !out.running) { out.command = ["python3", Quickshell.shellPath("scripts/usb-sticks.py"), "eject", usb.dev]; out.running = true } }
    Process { id: out; onExited: code => {
        if (code === 0 && news.usb) { news.usb = Object.assign({}, news.usb, { gone: true }); news.hub.flash("usb", "", news.usb.name, -1, true) }
        else news.hub.fail("", "The stick is still in use") } }

    // ── a second screen ──
    property var names: null
    property bool chosen: false               // the person just picked how it is used: its coming back is no news
    function look() {
        const list = Quickshell.screens, before = names; names = list.map(s => s.name);
        if (before === null || chosen) return;
        const s = list.filter(x => before.indexOf(x.name) < 0)[0];
        if (s && list.length > 1) { screen = { id: s.name, name: s.model, w: s.width, h: s.height, port: S.port(s.name), first: list.filter(x => x !== s)[0].name }; hub.flash("screen", "", s.name, -1, true) }
    }
    Timer { interval: 4000; running: true; onTriggered: news.look() }
    Connections { target: Quickshell; function onScreensChanged() { if (news.names !== null) settle.restart() } }
    Timer { id: settle; interval: 800; onTriggered: news.look() }
    Timer { id: calm; interval: 10000; onTriggered: news.chosen = false }
    function useScreen(how) { if (!screen) return; chosen = true; calm.restart(); Quickshell.execDetached(S.screenCommand(how, screen.id, screen.first)) }

    // ── a recording ── scripts/screen-record.sh joins its parts before it takes its own file away
    property int secs: 0
    Connections { target: Recorder
        function onElapsedChanged() { if (Recorder.elapsed > 0) news.secs = Recorder.elapsed }
        function onActiveChanged() { if (Recorder.active) news.secs = 0; else if (!saved.running) saved.running = true } }
    Process { id: saved
        command: ["sh", "-c", 'd="${XDG_STATE_HOME:-$HOME/.local/state}/nixos-rice"; for i in $(seq 1 100); do [ -e "$d/wf-recorder.parts" ] || break; sleep 0.2; done; f="$(cat "$d/wf-recorder.last")"; [ -s "$f" ] && stat -c "%s %n" "$f"']
        stdout: StdioCollector { onStreamFinished: { const m = /^(\d+) (.+)$/.exec(this.text.trim()); if (m) { news.recorded = { size: +m[1], path: m[2], secs: news.secs }; news.hub.flash("recorded", "", "", -1, true) } } } }
}
