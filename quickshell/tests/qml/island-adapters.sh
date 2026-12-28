#!/usr/bin/env bash
# Tests the island's adapter services (modules/island/services) against fake
# YEMI-Shell services: each latto-named member must carry our data, and must
# be a safe empty value (false, "", 0, []) when there is no player, battery or
# device. A real Quickshell runs the checks; no window is shown.
#   bash quickshell/tests/qml/island-adapters.sh     exit 0 = all pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/." "$tmp/"

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/services"
import "services" as Fake
import "modules/pill/Singletons" as FakePill
import "singletons" as FakeS
ShellRoot {
    id: shellRoot
    property var results: []
    function check(name, got, want) {
        var ok = got === want;
        console.log("RESULT " + (ok ? "PASS " : "FAIL ") + name + (ok ? "" : " -> " + JSON.stringify(got) + " (expected " + JSON.stringify(want) + ")"));
        if (!ok) bad++;
    }
    property int bad: 0
    Component.onCompleted: {
        // (a) a playing player, a battery, a microphone in use
        Fake.Players.active = { identity: "Spotify", isPlaying: true, trackTitle: "Song", trackArtist: "Band",
            trackAlbum: "LP", trackArtUrl: "file:///a.png", lengthSupported: true, length: 200, position: 50,
            shuffle: false, shuffleSupported: true, canTogglePlaying: true, canGoNext: true, canGoPrevious: true,
            canSeek: true, positionChanged: function() {} };
        Fake.Audio.volume = 0.4;
        Fake.Brightness.brightness = 0.7; Fake.Brightness.backlightDevice = "intel_backlight";
        FakePill.Battery.present = true; FakePill.Battery.pct = 81; FakePill.Battery.charging = true;
        FakePill.Battery.stateLabel = "Charging";
        Fake.Privacy.micActive = true; Fake.Privacy.screenSharing = true;
        Fake.IdleInhibitor.inhibited = false;
        Fake.Hyprsunset.enabled = false;
        check("Media.playing", Media.playing, true);
        check("Media.title", Media.title, "Song");
        check("Media.artist", Media.artist, "Band");
        check("Media.source", Media.source, "Spotify");
        check("Media.length", Media.length, 200);
        check("Audio.volume", Audio.volume, 0.4);
        Audio.setVolume(0.6);
        check("Audio.setVolume reaches ours", Fake.Audio.lastSet, 0.6);
        check("Brightness.available", Brightness.available, true);
        check("Brightness.level", Brightness.level, 0.7);
        Brightness.set(0.3);
        check("Brightness.set reaches ours", Fake.Brightness.lastSet, 0.3);
        check("Battery.available", Battery.available, true);
        check("Battery.percent", Battery.percent, 81);
        check("Battery.charging", Battery.charging, true);
        check("Privacy.microphone", Privacy.microphone, true);
        check("Privacy.recording", Privacy.recording, true);
        check("Privacy.camera (no source yet)", Privacy.camera, false);
        check("Caffeine off", Caffeine.active, false);
        Caffeine.toggle();
        check("Caffeine.toggle turns keep-awake on", Caffeine.active, true);
        check("one inhibitor running", Fake.IdleInhibitor.processes, 1);
        Caffeine.toggle();
        check("Caffeine.toggle turns keep-awake off", Caffeine.active, false);
        check("no inhibitor left", Fake.IdleInhibitor.processes, 0);
        // night light started outside the island: running, but requested is false
        Fake.Hyprsunset.enabled = true;
        check("NightLight.active", NightLight.active, true);
        NightLight.toggle();
        check("NightLight.toggle stops a night light started elsewhere", Fake.Hyprsunset.lastAction, "kill");
        check("NightLight off", NightLight.active, false);
        NightLight.toggle();
        check("NightLight.toggle starts it", Fake.Hyprsunset.lastAction, "start");
        // (b) nothing there
        Fake.Players.active = null;
        FakePill.Battery.present = false; FakePill.Battery.pct = 0;
        check("no player: Media.playing", Media.playing, false);
        check("no player: Media.title", Media.title, "");
        check("no player: Media.art", Media.art, "");
        check("no player: Media.length", Media.length, 0);
        Media.toggle(); Media.next(); Media.seek(0.5);
        Fake.Brightness.backlightDevice = "";
        check("no backlight: Brightness.available", Brightness.available, false);
        check("no backlight: Brightness.level", Brightness.level, 0);
        check("no battery: Battery.available", Battery.available, false);
        check("no battery: Battery.percent", Battery.percent, 0);
        // notifications: one server (Notifs), one Do Not Disturb (Flags.dnd)
        FakeS.Flags.dnd = false;
        check("DND follows Flags.dnd (off)", Notifications.doNotDisturb, false);
        FakeS.Flags.dnd = true;
        check("DND follows Flags.dnd (on)", Notifications.doNotDisturb, true);
        Notifications.setDoNotDisturb(false);
        check("island DND toggle writes Flags.dnd", FakeS.Flags.dnd, false);
        var note = { id: 7, summary: "Hi", body: "", urgency: 1, expireTimeout: -1, actions: [], appName: "app" };
        FakePill.Notifs.tracked = [note];
        check("history from the shell server", Notifications.history.length, 1);
        check("count from the shell server", Notifications.count, 1);
        FakePill.Notifs.popups = [note];
        var shown = Activities.find("notification");
        check("a popup becomes an island banner", !!shown && shown.data.notification === note, true);
        check("the bannered popup leaves Notifs.popups", FakePill.Notifs.popups.length, 0);
        FakeS.Flags.barStyle = "pill";
        var pillNote = { id: 8, summary: "For the pill", body: "", urgency: 1, expireTimeout: -1, actions: [], appName: "app" };
        FakePill.Notifs.popups = [pillNote];
        check("pill style: popup stays for the pill toast", FakePill.Notifs.popups.length, 1);
        check("pill style: no island banner", !!Activities.find("notification") && Activities.find("notification").data.notification === pillNote, false);
        FakePill.Notifs.popups = [];
        FakeS.Flags.barStyle = "island";
        // an id that comes back after its notification closed banners again
        var reused = Qt.createQmlObject('import QtQuick; QtObject { property int id: 9; property string summary: "again"; property string body: ""; property int urgency: 1; property int expireTimeout: -1; property var actions: []; property string appName: "x"; signal closed(int reason) }', shellRoot);
        FakePill.Notifs.popups = [reused];
        Activities.dismiss("notification");
        reused.closed(1);
        FakePill.Notifs.popups = [reused];
        var again = Activities.find("notification");
        check("a reused id banners again after close", !!again && again.data.notification === reused, true);
        Notifications.clearAll();
        check("clearAll reaches the shell server", FakePill.Notifs.cleared, 1);
        // network: no Wi-Fi device, then one network
        check("no wifi: networks", Network.networks.length, 0);
        check("no wifi: wifiEnabled", Network.wifiEnabled, false);
        check("no wifi: offline", Network.connections.length, 0);
        var ap = { ssid: "Home", strength: 70, active: true, security: "2", isSecure: true };
        Fake.Network.saved = ["Home"]; Fake.Network.wifiEnabled = true;
        Fake.Network.networks = [ap]; Fake.Network.active = ap; Fake.Network.ssid = "Home";
        check("network row ssid", Network.networks[0].ssid, "Home");
        check("network row signal", Network.networks[0].signal, 70);
        check("network row known", Network.networks[0].known, true);
        check("network row secure", Network.networks[0].secure, true);
        check("connected name", Network.connections.length > 0 ? Network.connections[0].name : "", "Home");
        Network.connect({ ssid: "Cafe" }, "pw");
        check("connect reaches ours", Fake.Network.lastConnect, "Cafe");
        check("connecting shows the ssid", Network.connecting, "Cafe");
        Fake.Network.connectionFailed("Wrong password");
        check("failure: failedSsid", Network.failedSsid, "Cafe");
        check("failure: error", Network.error, "Wrong password");
        check("failure: not connecting", Network.connecting, "");
        // stats in latto's units (percent, GiB, bytes/s)
        Fake.SystemUsage.cpuPerc = 0.25; Fake.SystemUsage.memUsed = 4 * 1073741824; Fake.SystemUsage.memTotal = 16 * 1073741824;
        Fake.SystemUsage.downloadSpeed = 1000;
        check("stats cpu percent", SystemStats.cpu, 25);
        check("stats memory percent", SystemStats.memory, 25);
        check("stats memory GiB", SystemStats.memoryUsedGiB, 4);
        check("stats down rate", SystemStats.downRate, 1000);
        check("stats started our sampler", Fake.SystemUsage.active, true);
        // clipboard and calendar from the pill singletons
        FakePill.Cliphist.entries = [{ id: "12", preview: "hello" }, { id: "13", preview: "x" }];
        check("clipboard items", Clipboard.items.length, 2);
        check("clipboard text", Clipboard.items[0].text, "hello");
        Clipboard.copy("13");
        check("clipboard copy reaches ours", FakePill.Cliphist.copied ? FakePill.Cliphist.copied.id : "", "13");
        Clipboard.clear();
        check("clipboard clear reaches ours", FakePill.Cliphist.wiped, 1);
        FakePill.Events.events = [{ date: Qt.formatDate(new Date(), "yyyy-MM-dd"), time: "09:00", text: "Standup" },
                                  { date: "1999-01-01", time: "", text: "Old" }];
        check("calendar: today only", Calendar.events.length, 1);
        check("calendar title", Calendar.events[0].title, "Standup");
        // settings constants and the agents stub
        check("Settings.hideInFullscreen", Settings.hideInFullscreen, true);
        check("Settings.calendarEnabled", Settings.calendarEnabled, true);
        check("Claude stub count", Claude.count, 0);
        check("Claude stub current", Claude.current, null);
        // leaving island style stops the island's own clocks and pollers
        FakeS.Flags.dnd = false;
        IslandState.live = true;
        Timers.startPomodoro();
        check("pomodoro runs while the island is live", Timers.pomodoro, true);
        check("focus phase turns DND on", FakeS.Flags.dnd, true);
        check("downloads poll while live", Downloads.timer.running, true);
        IslandState.live = false;
        check("leaving the island stops the pomodoro", Timers.pomodoro, false);
        check("leaving the island gives DND back", FakeS.Flags.dnd, false);
        check("leaving the island stops the downloads poll", Downloads.timer.running, false);
        console.log("RESULT DONE bad=" + bad);
        Qt.quit();
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errs="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|Unable to assign' || true)"
out="$(printf '%s\n' "$log" | grep -E "RESULT" | sed 's/^.*RESULT //')"
printf '%s\n' "$out"
[ -n "$errs" ] && { printf 'QML errors:\n%s\n' "$errs" | head -20; exit 1; }
printf '%s\n' "$out" | grep -q '^DONE bad=0$'
