#!/usr/bin/env bash
# Loads the island's compact and expanded views (and every tab) in a real
# Quickshell, against stub YEMI-Shell singletons and fake services, and fails
# if any QML load or binding error is logged. No window is shown.
#   bash quickshell/tests/qml/island-load.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/modules" "$tmp/singletons" "$tmp/services"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
# Lyrics come from lrclib.net through curl: a fake curl answers offline.
mkdir -p "$tmp/bin"
cat > "$tmp/bin/curl" <<'SH'
#!/bin/sh
# Like lrclib for a song whose Spotify length differs: the exact lookup
# misses (curl -f exits 22), the search finds it.
case "$*" in
  *api/get*) exit 22 ;;
  *api/search*) printf '%s' '[{"duration":195,"syncedLyrics":"[00:00.00] wrong version"},{"duration":201,"syncedLyrics":"[00:00.00] fake line one\n[00:30.00] fake line two"}]' ;;
esac
SH
chmod +x "$tmp/bin/curl"
export PATH="$tmp/bin:$PATH"
# Fakes for the shell's own services and singletons the adapters read.
cp -r "$here/fakes/." "$tmp/" 2>/dev/null || true

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/components"
import "modules/island/components/tabs"
import "modules/island/services"
import "modules/island/theme"
import "singletons" as FakeS
import "services" as FakeSvc
ShellRoot {
    // Background services the island starts (IslandRoot.background).
    readonly property var background: [Hud, Lyrics, Clipboard, Caffeine, Privacy, Downloads, Timers, Bluetooth,
        Network, Calendar, Notifications, Claude, NightLight]
    property var views: Item {
        width: 600; height: 300
        CompactView { id: cvIdle; width: 210; height: 36; mode: "idle" }
        CompactView { width: 340; height: 36; mode: "media" }
        ExpandedView { id: ev; width: 564; height: 240; screenName: "DP-1" }
        CalendarTab {} SettingsTab { id: st } ClipboardTab {} MediaTab { id: mt; width: 564; height: 200 } NotificationsTab {} OverviewTab {} StatsTab {} TimersTab {}
    }
    function lum(c) {
        function ch(v) { return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4); }
        // Alpha blended over black, which is what the island's surface is close to.
        return 0.2126 * ch(c.r * c.a) + 0.7152 * ch(c.g * c.a) + 0.0722 * ch(c.b * c.a);
    }
    function contrast(a, b) { var x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05); }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    // Media page (card 7 + wave): the wave travels while playing, lies flat when
    // paused, and a seek on it moves the player.
    QtObject {
        id: song
        property bool isPlaying: true
        property string trackTitle: "T"; property string trackArtist: "A"; property string trackAlbum: ""
        property string trackArtUrl: ""; property string identity: "P"
        property bool lengthSupported: true; property real length: 200; property real position: 50
        property bool shuffle: false; property bool shuffleSupported: true
        property bool canTogglePlaying: true; property bool canSeek: true
    }
    Timer { interval: 300; running: true; onTriggered: FakeSvc.Players.active = song }
    Timer {
        interval: 1200; running: true
        onTriggered: {
            var w = find(mt, "mediaWave");
            mediaPaused.playOk = !!w && w.liveAmplitude > 1 && Math.abs(w.value - 0.25) < 0.01;
            if (w) w.seekRequested(0.5);
            mediaPaused.seekOk = song.position === 100;
            song.isPlaying = false; mediaPaused.start();
        }
    }
    Timer {
        id: mediaPaused; property bool playOk: false; property bool seekOk: false; interval: 700
        onTriggered: {
            var w = find(mt, "mediaWave");
            // Header: buttons hidden until hover; pin holds the island open, collapse closes it.
            var btns = find(mt, "mediaHeaderButtons"), pin = find(mt, "mediaPin"), col = find(mt, "mediaCollapse");
            var hiddenOk = !!btns && !btns.out && pin.opacity === 0;
            var holdsBefore = IslandState.holds;
            mt.pinned = true;
            var pinOk = IslandState.holds === holdsBefore + 1 && btns.out;
            var closed = false; var c = IslandState.closeRequested.connect(function() { closed = true; });
            col.clicked();
            var colOk = closed && !mt.pinned && IslandState.holds === holdsBefore;
            if (!hiddenOk || !pinOk || !colOk) console.log("header bad hidden=" + hiddenOk + " pin=" + pinOk + " collapse=" + colOk);
            // Volume ends in line with play/pause; the lyrics button is at the far right.
            var loudI = find(mt, "mediaLoud"), pp = find(mt, "mediaPlayPause"), lbI = find(mt, "mediaLyricsButton"), vrow = find(mt, "mediaVolumeRow");
            var ppEnd = pp.mapToItem(vrow, pp.width, 0).x, loudEnd = loudI.mapToItem(vrow, loudI.width, 0).x;
            var layoutOk = Math.abs(loudEnd - ppEnd) < 1 && Math.abs(lbI.x + lbI.width - vrow.width) < 1 && lbI.x - loudEnd > 40;
            if (!layoutOk) console.log("volume layout bad loudEnd=" + loudEnd + " ppEnd=" + ppEnd + " lyricsX=" + lbI.x + " rowW=" + vrow.width);
            // Bottom row: the lyric line at rest when there are lyrics, else the volume bar.
            var row = find(mt, "mediaBottomRow"), lyr = find(mt, "mediaLyric");
            var volFirst = !!row && row.showing === "volume";
            Lyrics.lines = [{ time: 0, text: "hello there" }];
            var lyricOk = volFirst && row.showing === "lyric" && lyr.text === "hello there";
            Lyrics.lines = [];
            lyricOk = lyricOk && row.showing === "volume";
            // Lyrics button: switches to the lyric card (lyrics list beside the
            // cover, the sung line current) and back; the setting is untouched.
            var lb = find(mt, "mediaLyricsButton"), list = find(mt, "mediaLyricList");
            Lyrics.lines = [{ time: 0, text: "one" }, { time: 1, text: "two" }];
            if (lb) lb.clicked();
            var btnOk = !!lb && mt.lyricView === true && FakeS.Flags.islandLyrics === true
                && !!list && list.count === 2 && list.currentIndex === Lyrics.currentIndex && row.showing === "volume";
            if (lb) lb.clicked();
            btnOk = btnOk && mt.lyricView === false;
            // The Settings tab's Lyrics switch turns lyrics off: flag saved, lines cleared.
            var lt = find(st, "islandLyricsToggle");
            if (lt) lt.clicked();
            btnOk = btnOk && !!lt && FakeS.Flags.islandLyrics === false && Settings.showLyrics === false && Lyrics.lines.length === 0;
            FakeS.Flags.islandLyrics = true;
            lyricOk = lyricOk && btnOk;
            if (!lyricOk) console.log("lyric row bad btn=" + btnOk + "  volFirst=" + volFirst + " showing=" + (row && row.showing));
            var ok = playOk && seekOk && w.liveAmplitude === 0 && hiddenOk && pinOk && colOk && lyricOk && layoutOk;
            console.log("RESULT MEDIA " + (ok ? "ok" : "bad play=" + playOk + " seek=" + seekOk + " flat=" + (w && w.liveAmplitude)));
            Lyrics.lines = []; IslandState.live = true; lyricsFetchCheck.start();
        }
    }
    // Lyrics for the song already playing when the island turns live (shell
    // start): the fetch must happen then, not only on the next track change.
    // Started by the media check when it is done, so the two do not overlap.
    Timer {
        id: lyricsFetchCheck; interval: 500
        onTriggered: console.log("RESULT LYRICSFETCH " + (Lyrics.lines.length === 2 && Lyrics.lines[0].text === "fake line one" ? "ok" : "bad lines=" + Lyrics.lines.length))
    }
    // Workspace switch: the label rolls in place of the clock, then the clock rolls back.
    Timer { interval: 500; running: true; onTriggered: cvIdle.workspaceLabel = "3" }
    Timer {
        interval: 1500; running: true
        onTriggered: {
            var tick = find(cvIdle, "islandWorkspaceTick"), lbl = find(cvIdle, "islandWorkspaceLabel"), clk = find(cvIdle, "islandClock");
            var inOk = !!tick && !!clk && lbl.text === "3" && tick.opacity === 1 && clk.opacity === 0;
            cvIdle.workspaceLabel = "";
            wsBack.inOk = inOk; wsBack.start();
        }
    }
    Timer {
        id: wsBack; property bool inOk: false; interval: 600
        onTriggered: {
            var tick = find(cvIdle, "islandWorkspaceTick"), clk = find(cvIdle, "islandClock");
            var ok = inOk && tick.opacity === 0 && clk.opacity === 1 && cvIdle.width === 210;
            console.log("RESULT WORKSPACE " + (ok ? "ok" : "bad in=" + inOk));
        }
    }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            // The gear opens the island's own Settings tab; the pill is never touched.
            var btn = find(ev, "islandTab_settings");
            if (btn) btn.activated();
            var gearOk = !!btn && ev.activeTab === "settings" && FakeS.PillState.lastSurface === "";
            // Island Settings: Bar style and Glass write the shell's flags.
            var toPill = find(st, "islandBarStylePill"), glass = find(st, "islandGlassToggle");
            if (toPill) toPill.clicked();
            var styleOk = !!toPill && FakeS.Flags.barStyle === "pill";
            FakeS.Flags.islandGlass = true;
            if (glass) glass.clicked();
            var glassOk = !!glass && FakeS.Flags.islandGlass === false && Settings.glass === false;
            // Dock: Auto-hide on/off and the hover wave on/off.
            var autoHide = find(st, "islandDockAutoHide"), magnify = find(st, "islandDockMagnify");
            FakeS.Flags.islandDockMode = "autohide"; FakeS.Flags.islandDockMagnify = true;
            if (autoHide) autoHide.clicked();
            if (magnify) magnify.clicked();
            var dockOk = !!autoHide && !!magnify && FakeS.Flags.islandDockMode === "always" && FakeS.Flags.islandDockMagnify === false;
            if (autoHide) autoHide.clicked();
            dockOk = dockOk && FakeS.Flags.islandDockMode === "autohide";
            glassOk = glassOk && dockOk;
            FakeS.Flags.islandGlass = true; FakeS.Flags.barStyle = "island";
            console.log("RESULT SETTINGS " + (gearOk && styleOk && glassOk ? "ok" : "missing gear=" + gearOk + " style=" + styleOk + " glass=" + glassOk));
            // Text must stay readable on the island in a real dark palette.
            var c1 = contrast(Theme.text, Theme.island), c3 = contrast(Theme.textTertiary, Theme.island);
            console.log("RESULT CONTRAST " + (c1 >= 7 && c3 >= 3 ? "ok" : "low") + " text=" + c1.toFixed(1) + " tertiary=" + c3.toFixed(1));
            // Glass: the island's fill is see-through so Hyprland's layer blur shows.
            console.log("RESULT GLASS " + (Settings.glass === true && Theme.island.a > 0.4 && Theme.island.a < 0.8 ? "ok" : "off") + " alpha=" + Theme.island.a.toFixed(2));
            tabsCheck.start();
        }
    }
    // Tab row: every tab is a drawn line icon, the old capsule and separate gear
    // are gone, and only the active tab (settings, clicked above) has its dot.
    LineIcon { id: probe }
    Timer {
        id: tabsCheck; interval: 600
        onTriggered: {
            var names = ev.enabledTabs, ok = names.length === 8 && !!find(ev, "islandTabRow") && !find(ev, "islandSettingsButton");
            for (var i = 0; i < names.length; i++) {
                var t = find(ev, "islandTab_" + names[i]), dot = t ? find(t, "islandTabDot") : null;
                var want = names[i] === "settings" ? 1 : 0;
                if (!t || !dot || dot.opacity !== want || !(probe.paths[ev.tabs[names[i]].icon] || "")) { ok = false; console.log("tab bad " + names[i]); }
            }
            console.log("RESULT TABS " + (ok ? "ok" : "bad"));
            FakeSvc.Players.active = null;
            console.log("RESULT LOADED"); Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|Cannot |is not defined|Type .* unavailable|failed to load|Unable to assign' | grep -v 'Cannot open' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT LOADED'; then
    printf '%s\n' "$log" | tail -20
    echo "DONE bad=1 (did not finish loading)"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT SETTINGS ok'; then
    printf '%s\n' "$log" | grep 'RESULT SETTINGS'
    echo "island settings: gear must open the island Settings tab; Bar style and Glass must write Flags"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT WORKSPACE ok' \
   || grep -q 'Activities.show("workspace"' "$qs_root/modules/island/IslandWindow.qml"; then
    printf '%s\n' "$log" | grep 'RESULT WORKSPACE'
    echo "workspace switch must roll the name in place of the clock, not widen the island as an alert"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT LYRICSFETCH ok'; then
    printf '%s\n' "$log" | grep 'RESULT LYRICSFETCH'
    echo "lyrics: the song playing when the island starts must get its lyrics"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT MEDIA ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT MEDIA|header bad|lyric row bad|volume layout bad'
    echo "media page: wave must travel while playing, flatten when paused, and seek the player"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT TABS ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT TABS|tab bad'
    echo "tab row must be line icons with a dot under the active tab only"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT CONTRAST ok'; then
    printf '%s\n' "$log" | grep 'RESULT CONTRAST'
    echo "island text is unreadable on the island surface"
    echo "DONE bad=1"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT GLASS ok'; then
    printf '%s\n' "$log" | grep 'RESULT GLASS'
    echo "island glass fill missing (Settings.glass, translucent Theme.island)"
    echo "DONE bad=1"
    exit 1
fi
if [ -n "$bad" ]; then
    printf '%s\n' "$bad" | head -20
    echo "DONE bad=$(printf '%s\n' "$bad" | wc -l)"
    exit 1
fi
echo "DONE bad=0"
