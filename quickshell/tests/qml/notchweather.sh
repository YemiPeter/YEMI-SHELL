#!/usr/bin/env bash
# The island's Weather page, layout C (qi/yemi/notchweather/NotchWeather.qml; owner, 2026-12-25): it loads
# against the real shell with sample weather put into rosa's WeatherState (no network), shows the temperature,
# the next hours, the four tiles (feels like, humidity with the dew point, wind in words, the next sun event)
# and the seven days; rain shows falling streaks, a clear sky none; no weather shows dashes, not errors.
# Checks that rosa's page 1 is this page (patch rosaweather) and that Home's weather card, Calendar's day
# weather and the strip's weather card open it. SHOT=<dir> saves a picture per sky there
# (drawn with OpenGL so rosa's moving skies show; FRAMES=<dir> also saves 60 frames of rain).
#   bash quickshell/tests/qml/notchweather.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "qi/yemi/notchweather" as NWx
import "qi/yemi/notchweather/notchweather.js" as W
ShellRoot {
    id: root
    FloatingWindow {
        implicitWidth: W.WIDTH; implicitHeight: W.HEIGHT
        color: "#17181b"
        Rectangle { id: shot; width: W.WIDTH; height: W.HEIGHT; color: "#17181b"
            NWx.NotchWeather { id: page; x: 22; y: 16; width: W.WIDTH - 44; height: W.HEIGHT - 44 }
        }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function texts(item, out) {
        out = out || [];
        if (item && item.text !== undefined && typeof item.text === "string" && item.visible) out.push(item.text);
        var kids = item ? item.children || [] : [];
        for (var i = 0; i < kids.length; i++) texts(kids[i], out);
        return out;
    }
    function snap(name) { var d = Quickshell.env("SHOT"); if (d) shot.grabToImage(r => r.saveToFile(d + "/" + name + ".png")); }
    function weather(code, day) {
        var S = WeatherState;
        S.requestGeneration++; S.loc = "";   // any answer already on its way is dropped
        S.tempC = code === 73 ? -2 : 27.4; S.feelsLikeC = code === 73 ? -6 : 29.2; S.humidity = 64; S.windSpeed = 12;
        S.weatherCode = code; S.description = S._conditionFor(code); S.isDay = day;
        S.sunrise = "06:12"; S.sunset = "18:47";
        S.hourly = [["2026-12-25T13:00", code], ["2026-12-25T14:00", 1], ["2026-12-25T15:00", 2], ["2026-12-25T16:00", 61]]
            .map((h, i) => ({ time: h[0], temp: 27 + i, code: h[1], isDay: day }));
        S.forecast = [[23, 30, code], [22, 27, 61], [21, 25, 95], [22, 28, 3], [23, 31, 0], [24, 32, 0], [23, 30, 2]]
            .map((d, i) => ({ date: "2026-12-" + (25 + i), tempMin: d[0], tempMax: d[1], code: d[2] }));
        S.available = true;
    }
    property var bad: []
    property int step: 0
    readonly property var skies: [["sun", 0, true], ["partly", 2, true], ["cloud", 3, true], ["fog", 45, true], ["rain", 63, true], ["storm", 95, true], ["snow", 73, true], ["night", 0, false]]
    Timer {
        interval: 700; running: true; repeat: true
        onTriggered: {
            var s = step++;
            if (s === 0) {   // nothing yet
                WeatherState.available = false;
                return;
            }
            if (s === 1) {
                if (find(page, "weatherTemp").text !== "—°") bad.push("no-data temp " + find(page, "weatherTemp").text);
                weather(63, true);
                return;
            }
            if (s === 2) {
                var t = texts(page);
                for (var want of ["27°", "Now", "14", "29°", "Warmer than it reads", "64 %", "Dew point 20°", "12", "km/h · gentle breeze", "Today", "Sat", "32°"])
                    if (t.indexOf(want) < 0) bad.push("missing " + want);
                var sunT = find(page, "weatherTile-sun");
                if (!sunT) bad.push("no sun tile");
                var rain = find(page, "weatherNow").children.filter(c => c.count !== undefined && c.radius !== undefined)[0];
                if (!rain || !rain.visible) bad.push("no rain streaks while raining");
                return;
            }
            if (s === 3) {
                weather(0, true);
                return;
            }
            if (s === 4) {
                var r2 = find(page, "weatherNow").children.filter(c => c.count !== undefined && c.radius !== undefined)[0];
                if (r2 && r2.visible) bad.push("rain streaks on a clear day");
                if (Quickshell.env("FRAMES")) { weather(63, true); framing = 1; }
                return;
            }
            if (framing > 0 && framing <= 60) { step--; return; }   // wait while the frames are taken
            var i = s - 5;
            if (Quickshell.env("SHOT") && i < skies.length * 2) {
                var k = skies[Math.floor(i / 2)];
                if (i % 2 === 0) weather(k[1], k[2]); else snap("weather-" + k[0]);
                return;
            }
            console.log("RESULT NOTCHWEATHER " + (bad.length ? bad.join("; ") : "ok"));
            Qt.quit();
        }
    }
    property int framing: 0
    // rain frames at 25 a second, each saved before the next is taken
    Timer { interval: 40; running: root.framing > 0 && root.framing <= 60 && !root.grabbing; repeat: true
        onTriggered: { root.grabbing = true; var n = root.framing;
            shot.grabToImage(r => { r.saveToFile(Quickshell.env("FRAMES") + "/f" + String(n).padStart(3, "0") + ".png"); root.framing++; root.grabbing = false; }); } }
    property bool grabbing: false
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 120 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchweather/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHWEATHER ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHWEATHER' || printf '%s\n' "$log" | tail -25
    fail=1
fi
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: Weather page' "$d" && grep -qF '|| panel.page===8 || panel.page===1' "$d" \
  || { echo "rosa is not patched for the Weather page (run qi/tools/qi-yemi.py)"; fail=1; }
# every weather spot opens this page: the strip's weather card, Home's weather card, Calendar's day weather
h="$qs_root/qi/yemi/notchhome/NotchHome.qml"
grep -qF 'TapHandler { objectName: "notchWeatherOpen"; enabled: !root.editingPlace; onTapped: root.pageRequested(1) }' "$h" \
  && grep -qF 'TapHandler { objectName: "notchDayWeatherOpen"; onTapped: root.pageRequested(1) }' "$h" \
  && grep -qF 'TapHandler { gesturePolicy: TapHandler.ReleaseWithinBounds; onTapped: root.startPlaceEdit() }' "$h" \
  && grep -qF 'strip.pageRequested(1)' "$qs_root/qi/yemi/notchwidgets/WidgetStrip.qml" \
  || { echo "a weather spot does not open the Weather page"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchweather" || { echo "FAIL notchweather"; exit 1; }
