#!/usr/bin/env bash
# The Quickintosh layer's services (qi/services) use YEMI-Shell's own services
# where both exist (docs/QUICKINTOSH-IMPORT.md, phase 2). Runs a real Quickshell
# against fakes of ours, with a throwaway state folder, and checks:
#  - the player follows the shell's player-pick rule (services/Players): with
#    that rule reporting none, theirs reports none, even with Spotify running
#    (this check only bites when a real MPRIS player is on the session bus);
#  - night light drives services/Hyprsunset (one hyprsunset), warmth included;
#  - keep awake drives services/IdleInhibitor, with its timer;
#  - the YouTube artwork lookup (reads browser history) stays off;
#  - system usage, lyrics, calendar, pomodoro and the launcher are ours, in
#    their API; weather fetches nothing until a place is set.
#   bash quickshell/tests/qml/qi-services.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cp -r "$qs_root/qi" "$tmp/qi"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cp -r "$here/fakes/services" "$tmp/services"
# The bridges also read the shell's island lyrics/launcher and the pill's events.
mkdir -p "$tmp/modules/pill"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/pill-singletons" "$tmp/modules/pill/Singletons"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "services" as Ours
import "modules/island/services" as IslandSvc
import "modules/island/launcher/services" as YemiLauncher
import "modules/pill/Singletons" as PillS
ShellRoot {
    // Services start when first used; the real shell uses them from start-up.
    // Wi-Fi says "Scanning…" until its first network list arrives (not "No networks found").
    property string firstWifiMessage: ""
    Component.onCompleted: { firstWifiMessage = NetworkManager.emptyMessage; console.log("start " + ShellConfig.ready + " " + MprisState.hasPlayer) }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            // With the shell's rule reporting no player, theirs reports none either,
            // even when a real player (Spotify...) is on the session bus.
            Ours.Players.active = null;
            var playerOk = MprisState.activePlayer === null && !MprisState.hasPlayer && MprisState.youtubeKey === "";
            NightShift.toggle();
            var nightOn = Ours.Hyprsunset.lastAction === "start" && NightShift.enabled;
            NightShift.setTemperature(3000);
            var warmOk = Ours.Hyprsunset.temperature === 3000 && ShellConfig.options.session.nightTemperature === 3000;
            KeepAwake.start(30);
            var awakeOn = Ours.IdleInhibitor.inhibited && KeepAwake.enabled && KeepAwake.remainingMinutes === 30;
            KeepAwake.stop();
            var awakeOff = !Ours.IdleInhibitor.inhibited && !KeepAwake.enabled && KeepAwake.until === 0;
            // System usage: theirs reads ours (CPU 0-1 -> percent, bytes -> GB).
            Ours.SystemUsage.cpuPerc = 0.42; Ours.SystemUsage.memUsed = 2 * 1073741824; Ours.SystemUsage.memTotal = 8 * 1073741824;
            var usageOk = Math.abs(ResourcesState.cpuPercent - 42) < 0.01 && Math.abs(ResourcesState.memoryUsedGb - 2) < 0.01
                && Math.abs(ResourcesState.memoryPercent - 25) < 0.01;
            // Lyrics: ours, in their shape.
            IslandSvc.Lyrics.lines = [{ time: 1.5, text: "first" }, { time: 4, text: "second" }];
            var lyricsOk = LyricsState.lines.length === 2 && LyricsState.lines[0].t === 1.5 && LyricsState.lines[1].text === "second"
                && LyricsState.status === "ok" && LyricsState.indexAt(4) === 1;
            IslandSvc.Lyrics.lines = [];
            // Weather: no place set -> nothing fetched, not available.
            var weatherOk = WeatherState.configuredPlace === "" && !WeatherState.available;
            // Calendar: the pill's events.
            var today = Qt.formatDate(new Date(), "yyyy-MM-dd");
            PillS.Events.add(today, "", "09:00", "10:00", "standup");
            var calOk = CalendarState.events.some(e => e.title === "standup" && e.day === today && e.time === "09:00–10:00");
            // Pomodoro: ours.
            PomodoroState.start();
            var pomoOn = Ours.TimerService.lastAction === "start" && PomodoroState.running && PomodoroState.phase === "work";
            PomodoroState.skip();
            var pomoSkip = Ours.TimerService.lastAction === "skip" && PomodoroState.phase === "break";
            PomodoroState.reset();
            // Launcher: opens ours.
            LauncherState.openApplications();
            var launchOk = YemiLauncher.LauncherState.shown && YemiLauncher.LauncherState.pane === "apps";
            YemiLauncher.LauncherState.close();
            var wifiOk = firstWifiMessage === "Scanning…";
            var toneOk = String(NotificationAudio.selectedSource) === "file:///usr/share/sounds/freedesktop/stereo/message.oga";
            var ok = wifiOk && toneOk && playerOk && nightOn && warmOk && awakeOn && awakeOff && usageOk && lyricsOk && weatherOk && calOk && pomoOn && pomoSkip && launchOk;
            console.log("RESULT QISVC " + (ok ? "ok" : "bad wifi=" + firstWifiMessage + " tone=" + NotificationAudio.selectedSource + " player=" + playerOk + " night=" + nightOn + " warm=" + warmOk + " awakeOn=" + awakeOn
                + " awakeOff=" + awakeOff + " usage=" + usageOk + " lyrics=" + lyricsOk + " weather=" + weatherOk + " cal=" + calOk
                + " pomoOn=" + pomoOn + " pomoSkip=" + pomoSkip + " launch=" + launchOk));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QISVC ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT QISVC|ERROR' | head -20
    printf '%s\n' "$bad" | head -10
    echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
