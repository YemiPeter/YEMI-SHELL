#!/usr/bin/env bash
# The resting island (qi/yemi/notchrest; owner, 2026-12-26): the four clocks (two-tone by default, day, tiles,
# light) with the battery on the right, normal / low / charging, and none on a machine without a battery; and the
# five music faces (clock, song, record, glow, small): discs spin while playing, the square cover stays still, the bars
# dance. Checks rosa's pill shows them (patches rosarestface, rosarestmusic, rosawinglow). SHOT=<dir> saves sheets.
#   bash quickshell/tests/qml/notchrest.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Widgets
import "qi/yemi/notchrest" as NRx
ShellRoot {
    id: root
    readonly property var looks: ["twotone", "day", "tiles", "light"]
    readonly property var batts: [[78, false], [12, false], [64, true]]
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 250; color: "#0b0c0e"
        Grid { id: sheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                Rectangle { required property int index
                    readonly property string lk: root.looks[Math.floor(index / 3)]
                    readonly property var b: root.batts[index % 3]
                    width: 230; height: 36; radius: 18; color: "#1f2621"
                    NRx.RestFace { objectName: "face-" + parent.lk + "-" + (index % 3); anchors.centerIn: parent; look: parent.lk
                        now: new Date(2026, 11, 26, 14, 32); pct: parent.b[0]; charging: parent.b[1]; hasBattery: true } } }
            Rectangle { width: 230; height: 36; radius: 18; color: "#1f2621"
                NRx.RestFace { id: smartFace; objectName: "face-smart"; anchors.centerIn: parent; look: "twotone"; now: new Date(2026, 11, 26, 9, 5)
                    hasBattery: true; smart: true; pct: 74; charging: false } }
            Rectangle { width: 230; height: 36; radius: 18; color: "#1f2621"
                NRx.RestFace { id: noBatt; objectName: "face-nobattery"; anchors.centerIn: parent; look: "twotone"; now: new Date(2026, 11, 26, 9, 5); hasBattery: false } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 160; color: "#0b0c0e"
        Grid { id: msheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: ["clock", "song", "record", "glow", "small"]
                Rectangle { required property var modelData
                    width: 250; height: 38; radius: 19; color: modelData === "glow" ? Qt.tint("#262130", Qt.alpha("#ff6a88", 0.38)) : "#262130"
                    NRx.MusicFace { objectName: "music-" + parent.modelData; anchors.centerIn: parent; look: parent.modelData; playing: true
                        songTitle: "Blinding Lights"; artist: "The Weeknd"; progress: 0.42; tint: "#ff8fa8"; now: new Date(2026, 11, 26, 15, 7) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 160; color: "#0b0c0e"
        Grid { id: tsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: [["ring", 272], ["chip", 272], ["liquid", 272], ["tiles", 272], ["ring", 7]]
                Item { required property var modelData; width: 250; height: 38
                    Rectangle { anchors.fill: parent; radius: 19; color: "#18302b" }
                    NRx.TimerBack { objectName: "tback-" + parent.modelData[0] + "-" + parent.modelData[1]; anchors.fill: parent
                        liquid: parent.modelData[0] === "liquid"; level: parent.modelData[1] / 600; urgent: parent.modelData[1] <= 10 }
                    NRx.TimerFace { objectName: "timer-" + parent.modelData[0] + "-" + parent.modelData[1]; anchors.centerIn: parent; look: parent.modelData[0]
                        secsLeft: parent.modelData[1]; level: parent.modelData[1] / 600; name: "Tea"; now: new Date(2026, 11, 26, 15, 37) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 110; color: "#0b0c0e"
        Grid { id: wsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: [["ring", 745], ["chip", 745], ["tiles", 745], ["ring", 3725]]
                Rectangle { required property var modelData; width: 250; height: 38; radius: 19; color: "#262130"
                    NRx.StopwatchFace { objectName: "sw-" + parent.modelData[0] + "-" + parent.modelData[1]; anchors.centerIn: parent
                        look: parent.modelData[0]; secs: parent.modelData[1]; now: new Date(2026, 11, 26, 17, 52) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 110; color: "#0b0c0e"
        Grid { id: psheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: [["ring", "focus"], ["chip", "focus"], ["bar", "focus"], ["ring", "break"], ["chip", "longBreak"], ["bar", "break"]]
                Rectangle { required property var modelData; width: 250; height: 38; radius: 19; color: "#262130"
                    NRx.PomodoroFace { objectName: "pomo-" + parent.modelData[0] + "-" + parent.modelData[1]; anchors.centerIn: parent
                        look: parent.modelData[0]; phase: parent.modelData[1]; secs: parent.modelData[1] === "focus" ? 1122 : 252
                        phaseSecs: parent.modelData[1] === "focus" ? 1500 : 300; done: 2; rounds: 4; now: new Date(2026, 11, 26, 17, 52) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 160; color: "#0b0c0e"
        Grid { id: gsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: [["ring", 4], ["join", 4], ["app", 4], ["big", 4], ["ring", 0], ["big", 0], ["ring", -7]]
                Rectangle { required property var modelData; width: 250; height: 38; radius: 19; color: "#262130"
                    NRx.MeetingFace { objectName: "meet-" + parent.modelData[0] + "-" + parent.modelData[1]; anchors.centerIn: parent
                        look: parent.modelData[0]; title: "Standup"; link: "https://meet.google.com/abc-defg-hij"
                        nowMs: 1000000000000; startMs: 1000000000000 + parent.modelData[1] * 60000; progress: parent.modelData[1] > 0 ? 0.2 : 1 } } }
        }
    }
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: mcsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                ClippingRectangle { id: mcc; required property int index; readonly property string lk: ["who", "badges", "capsule", "mute"][Math.floor(index / 3)]; readonly property int st: index % 3
                    width: 250; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                    NRx.MicCamFace { objectName: "mc-" + mcc.lk + "-" + mcc.st; anchors.centerIn: parent; width: implicitWidth
                        look: mcc.lk; cam: mcc.st === 1; mic: true; muted: mcc.st === 2; app: mcc.st === 1 ? "Google Meet" : "Discord"; now: new Date(2026, 11, 26, 22, 26) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 900; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: psheet2; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                Item { id: pc; required property int index; readonly property string lk: ["bits", "ring", "parcel", "file"][Math.floor(index / 3)]; readonly property int n: index % 3
                    width: 285; height: 38
                    ClippingRectangle { anchors.centerIn: parent; width: pface.implicitWidth + 24; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                        NRx.ProgressFace { id: pface; objectName: "progress-" + pc.lk + "-" + pc.n; anchors.centerIn: parent; width: implicitWidth; look: pc.lk; now: new Date(2026, 11, 26, 22, 54)
                            job: [{ src: "copy", name: "a very long name for a film.mkv", part: 0.64, bytes: 9 }, { src: "download", name: "holiday.zip", part: -1, bytes: 84e6 }, { src: "update", name: "Installing updates", part: -1, bytes: 0, count: 12 }][pc.n] } } } }
        }
    }
    FloatingWindow {
        implicitWidth: 880; implicitHeight: 170; color: "#0b0c0e"
        Grid { id: wtsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 9
                Item { id: wtc; required property int index; readonly property string lk: ["apps", "message", "clear"][Math.floor(index / 3)]; readonly property int n: [1, 5, 120][index % 3]
                    width: 280; height: 38
                    ClippingRectangle { anchors.centerIn: parent; width: wtface.implicitWidth + 24; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                        NRx.WaitingFace { id: wtface; objectName: "waiting-" + wtc.lk + "-" + wtc.n; anchors.centerIn: parent; width: implicitWidth; look: wtc.lk; now: new Date(2026, 11, 27, 9, 20); base: "#262130"
                            items: { var o = []; for (var i = 0; i < wtc.n; i++) o.push([{ app: "Discord", who: "Ada", what: "See you at eight?", icon: "" }, { app: "Mail", who: "Weekly", what: "Numbers", icon: "" }, { app: "Calendar", who: "Sync", what: "Soon", icon: "" }, { app: "Fourth", who: "x", what: "y", icon: "" }][i % 4]); if (wtc.n === 120) o[0] = { app: "Mail", who: "A very long subject line for one mail that never ends", what: "and a body that goes on and on and on and on", icon: "" }; return o } } } } }
        }
    }
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: asheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                Item { id: ac; required property int index; readonly property string lk: ["cup", "coffee", "button", "ring"][Math.floor(index / 3)]; readonly property int n: [0, 42, 6][index % 3]
                    width: 250; height: 38
                    ClippingRectangle { anchors.centerIn: parent; width: aface.implicitWidth + 24; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                        NRx.AwakeBack { anchors.fill: parent; visible: ac.lk === "coffee"; level: aface.level }
                        NRx.AwakeFace { id: aface; objectName: "awake-" + ac.lk + "-" + ac.n; anchors.centerIn: parent; width: implicitWidth
                            look: ac.lk; left_ms: ac.n * 60000; total: ac.n ? 3600000 : 0; end: new Date(2026, 11, 26, 23, 30).getTime(); now: new Date(2026, 11, 26, 22, 48) } } } }
        }
    }
    FloatingWindow {
        implicitWidth: 800; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: dsheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: 12
                Item { id: dc; required property int index; readonly property string lk: ["sky", "button", "switch", "bell"][Math.floor(index / 3)]; readonly property int n: [0, 3, 12][index % 3]
                    width: 250; height: 38
                    ClippingRectangle { anchors.centerIn: parent; width: dface.implicitWidth + 24; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                        NRx.DndBack { anchors.fill: parent; visible: dc.lk === "sky"; held: dc.n }
                        NRx.DndFace { id: dface; objectName: "dnd-" + dc.lk + "-" + dc.n; anchors.centerIn: parent; width: implicitWidth
                            look: dc.lk; held: dc.n; now: new Date(2026, 11, 26, 22, 41) } } } }
        }
    }
    FloatingWindow {
        implicitWidth: 540; implicitHeight: 168; color: "#0b0c0e"
        Grid { id: rsheet; columns: 2; spacing: 10; padding: 10
            Repeater { model: ["stop", "dot", "chip", "camcorder", "beside"]
                ClippingRectangle { id: rc; required property string modelData; width: 250; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                    NRx.RecordFace { objectName: "rec-" + rc.modelData; anchors.centerIn: parent; width: implicitWidth
                        look: rc.modelData; beside: rc.modelData === "beside"; secs: 134; now: new Date(2026, 11, 26, 21, 10) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 540; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: hsheet; columns: 2; spacing: 10; padding: 10
            Repeater { model: [["chip", 86], ["chip", 97], ["gauge", 86], ["gauge", 97], ["embers", 86], ["embers", 97], ["fan", 86], ["fan", 97]]
                ClippingRectangle { id: hc; required property var modelData; width: 250; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16
                    NRx.HeatBack { objectName: "hback-" + hc.modelData[0] + "-" + hc.modelData[1]; anchors.fill: parent; visible: hc.modelData[0] === "embers"; temp: hc.modelData[1] }
                    NRx.HeatFace { objectName: "heat-" + hc.modelData[0] + "-" + hc.modelData[1]; anchors.centerIn: parent
                        look: hc.modelData[0]; temp: hc.modelData[1]; rpm: hc.modelData[1] > 90 ? 5400 : 3620; fanMax: 5800; now: new Date(2026, 11, 26, 20, 59) } } }
        }
    }
    FloatingWindow {
        implicitWidth: 820; implicitHeight: 220; color: "#0b0c0e"
        Grid { id: csheet; columns: 3; spacing: 10; padding: 10
            Repeater { model: [["bolt", 74], ["battery", 74], ["ring", 74], ["liquid", 74], ["time", 74], ["bolt", 100], ["ring", 100], ["time", 100], ["ring", 18, "low"], ["time", 6, "low"], ["liquid", 18, "low"], ["bolt", 6, "low"]]
                ClippingRectangle { id: cc; required property var modelData; width: 250; height: 38; color: "#262130"; bottomLeftRadius: 16; bottomRightRadius: 16     // cut to the notch, as the island does
                    NRx.ChargeBack { objectName: "cback-" + cc.modelData[0] + "-" + cc.modelData[1]; anchors.fill: parent
                        visible: cc.modelData[0] === "liquid"; level: cc.modelData[1] / 100; full: cc.modelData[1] >= 100
                        hue: cc.modelData[2] === "low" ? "#ffa94d" : "#51cf66" }
                    NRx.ChargeFace { objectName: "chg-" + cc.modelData[0] + "-" + cc.modelData[1]; anchors.centerIn: parent
                        look: cc.modelData[0]; pct: cc.modelData[1]; full: cc.modelData[1] >= 100; secsToFull: 2280;
                        mode: cc.modelData[2] || "charge"; secsToEmpty: 2880; now: new Date(2026, 11, 26, 20, 28) } } }
        }
    }
    function find(item, name) { if (!item) return null; if (item.objectName === name) return item; var k = item.children || []; for (var i = 0; i < k.length; i++) { var x = find(k[i], name); if (x) return x } return null }
    function texts(item, out) { if (!item) return out; if (item.text !== undefined && item.visible !== false && item.text !== "") out.push(String(item.text)); var k = item.children || []; for (var i = 0; i < k.length; i++) texts(k[i], out); return out }
    property var bad: []
    Timer { interval: 1500; running: true; onTriggered: {
        var t = texts(find(sheet, "face-twotone-0"), []).join("|");
        if (t.indexOf("14|:|32") < 0 || t.indexOf("78") < 0 || t.indexOf("78%") >= 0) bad.push("two-tone (the level inside, no %) " + t);
        if (texts(find(sheet, "face-day-0"), []).join("|").indexOf("Sat 26") < 0) bad.push("day: no day");
        if (texts(find(sheet, "face-light-0"), []).join("|").indexOf("2:32|PM") < 0) bad.push("light: not 12-hour");
        if (texts(find(sheet, "face-tiles-0"), []).filter(x => /^\d$/.test(x)).join("") !== "1432") bad.push("tiles digits");
        if (String(find(find(sheet, "face-twotone-1"), "restBattery").fillColor) !== "#ff6b6b") bad.push("low not red");
        if (!find(find(sheet, "face-twotone-2"), "restBolt").visible) bad.push("no bolt while charging");
        if (find(find(sheet, "face-twotone-0"), "restBolt").visible) bad.push("a bolt on battery");
        if (find(noBatt, "restBattery").visible) bad.push("a battery shows without one");
        if (find(smartFace, "restBattery").visible) bad.push("smart battery shows without a reason");
        smartFace.pct = 69;          // past the 70 mark: it pops up
        if (!find(smartFace, "restBattery").visible) bad.push("smart battery did not pop up past a tens mark");
        var w1 = find(sheet, "face-twotone-0").implicitWidth, w2 = noBatt.implicitWidth;
        if (!(w1 > w2 + 30)) bad.push("the battery does not widen the face: " + w1 + " vs " + w2);
        var tr = texts(find(tsheet, "timer-ring-272"), []).join("|");
        if (tr.indexOf("4:32") < 0 || tr.indexOf("Tea") < 0) bad.push("timer ring " + tr);
        var tc = texts(find(tsheet, "timer-chip-272"), []).join("|");
        if (tc.indexOf("15|:|37") < 0 || tc.indexOf("4:32") < 0) bad.push("timer chip (the clock and the chip) " + tc);
        if (texts(find(tsheet, "timer-tiles-272"), []).filter(x => /^\d$/.test(x)).join("") !== "0432") bad.push("timer tiles");
        if (!find(find(tsheet, "tback-liquid-272"), "timerLiquid").visible) bad.push("no liquid behind the liquid look");
        if (find(find(tsheet, "tback-ring-272"), "timerLiquid").visible) bad.push("liquid behind the ring look");
        if (!find(tsheet, "timer-ring-7").urgent || !find(find(tsheet, "tback-ring-7"), "timerUrgent").visible) bad.push("no red pulse in the last 10 seconds");
        if (find(tsheet, "timer-ring-272").urgent) bad.push("urgent with minutes left");
        if (texts(find(wsheet, "sw-ring-745"), []).join("|").indexOf("12:25") < 0) bad.push("stopwatch ring: no time");
        if (Math.abs(find(find(wsheet, "sw-ring-745"), "stopwatchRing").fill - 25 / 60) > 0.001) bad.push("stopwatch ring does not fill by the minute");
        var wc = texts(find(wsheet, "sw-chip-745"), []).join("|");
        if (wc.indexOf("17|:|52") < 0 || wc.indexOf("12:25") < 0) bad.push("stopwatch chip (the clock and the chip) " + wc);
        if (texts(find(wsheet, "sw-tiles-745"), []).filter(x => /^\d$/.test(x)).join("") !== "1225") bad.push("stopwatch tiles");
        if (texts(find(wsheet, "sw-ring-3725"), []).join("|").indexOf("1:02:05") < 0) bad.push("stopwatch past an hour");
        if (find(find(wsheet, "sw-chip-745"), "stopwatchRing").visible) bad.push("a ring on the chip look");
        var pr = find(psheet, "pomo-ring-focus");
        if (texts(pr, []).join("|").indexOf("18:42") < 0) bad.push("pomodoro ring: no time");
        if (String(find(pr, "pomodoroTime").color) !== "#ff7a59") bad.push("focus not coral");
        if (String(find(find(psheet, "pomo-ring-break"), "pomodoroTime").color) !== "#74c0fc") bad.push("break not blue");
        if (Math.abs(pr.remain - 1122 / 1500) > 0.001) bad.push("pomodoro ring: how much is left " + pr.remain);
        var dots = find(pr, "pomodoroDots").children.filter(d => d.objectName === "pomodoroDot");
        if (dots.length !== 4 || dots.filter(d => d.full).length !== 2) bad.push("pomodoro dots " + dots.length);
        if (texts(find(psheet, "pomo-chip-focus"), []).join("|").indexOf("17|:|52") < 0 || find(find(psheet, "pomo-chip-focus"), "pomodoroChip").text !== "Focus 18:42") bad.push("pomodoro chip (the clock and the chip)");
        if (find(find(psheet, "pomo-chip-longBreak"), "pomodoroChip").text !== "Long break 4:12") bad.push("long break chip");
        var pb = find(psheet, "pomo-bar-focus");
        if (!find(pb, "pomodoroBar").visible || Math.abs(find(pb, "pomodoroBarFill").width / find(pb, "pomodoroBar").width - (1 - 1122 / 1500)) > 0.02) bad.push("pomodoro bar does not fill");
        if (find(find(psheet, "pomo-ring-focus"), "pomodoroBar").visible) bad.push("a bar on the ring look");
        var mr = find(gsheet, "meet-ring-4");
        if (find(mr, "meetingWhen").text !== "in 4 min" || find(mr, "meetingTitle").text !== "Standup") bad.push("meeting ring: when and name");
        if (String(find(mr, "meetingWhen").color) !== "#9775fa") bad.push("meeting before it starts not purple");
        if (String(find(find(gsheet, "meet-ring-0"), "meetingWhen").color) !== "#51cf66" || find(find(gsheet, "meet-ring-0"), "meetingWhen").text !== "now") bad.push("meeting now not green");
        if (Math.abs(find(mr, "meetingRing").fill - 0.2) > 0.001 || find(find(gsheet, "meet-ring-0"), "meetingRing").fill !== 1) bad.push("meeting ring fill");
        if (find(find(gsheet, "meet-ring--7"), "meetingWhen").text !== "started 7 min ago") bad.push("meeting started");
        if (!find(find(gsheet, "meet-join-4"), "meetingJoin").visible || texts(find(gsheet, "meet-join-4"), []).join("|").indexOf("Standup|in 4 min") < 0) bad.push("meeting join");
        if (String(find(find(gsheet, "meet-app-4"), "meetingApp").color) !== "#00897b") bad.push("meeting app colour (Meet)");
        if (find(find(gsheet, "meet-big-4"), "meetingBig").text !== "4" || find(find(gsheet, "meet-big-0"), "meetingBig").text !== "Now") bad.push("meeting big minutes");
        if (find(find(gsheet, "meet-ring-4"), "meetingJoin").visible) bad.push("a Join button on the ring look");
        if (texts(find(csheet, "chg-bolt-74"), []).join("|").indexOf("20|:|28") < 0 || !find(find(csheet, "chg-bolt-74"), "chargeBolt").visible) bad.push("charge bolt: the clock and the bolt");
        if (find(find(csheet, "chg-bolt-100"), "chargeBolt").text !== "\u{f012c}") bad.push("charge bolt: no tick when full");
        if (!find(find(csheet, "chg-battery-74"), "chargeBattery").visible || !find(find(csheet, "chg-battery-74"), "chargeBattery").charging) bad.push("charge battery");
        if (find(find(csheet, "chg-ring-74"), "chargeRingText").text !== "74%" || Math.abs(find(find(csheet, "chg-ring-74"), "chargeRing").fill - 0.74) > 0.01) bad.push("charge ring");
        if (find(find(csheet, "chg-ring-100"), "chargeRingText").text !== "Full") bad.push("charge ring full");
        if (find(find(csheet, "chg-time-74"), "chargeTimeLeft").text !== "full in 38 min" || find(find(csheet, "chg-time-100"), "chargeTimeLevel").text !== "Charged") bad.push("charge time");
        if (find(find(csheet, "chg-liquid-74"), "chargeLiquidPct").text !== "74%" || !find(csheet, "cback-liquid-74").visible) bad.push("charge liquid");
        var pv = [0, 1, 2].map(i => find(find(psheet2, "progress-ring-" + i), "progressValue").text).join("|");
        if (pv !== "64%|84 MB|12 done") bad.push("progress: the numbers " + pv);
        var pbar = find(find(psheet2, "progress-file-0"), "progressBar"), ptray = find(find(psheet2, "progress-bits-0"), "progressTray");
        if (Math.abs(pbar.width / pbar.parent.width - 0.64) > 0.02 || Math.abs(ptray.height / ptray.parent.height - 0.64) > 0.02) bad.push("progress: the bar and the tray fill to the percentage");
        if (find(psheet2, "progress-ring-0").implicitWidth > 260) bad.push("progress: a long name must not stretch the island");
        if (find(find(psheet2, "progress-file-1"), "progressBadge").text !== "ZIP") bad.push("progress: the badge");
        if (Quickshell.env("SHOT")) psheet2.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/progress.png"));
        var tc = find(wtsheet, "waiting-clear-5"), tk = find(tc, "waitingClear"), tmid = tk.mapToItem(null, tk.width / 2, tk.height / 2);
        if (!tc.hitsClear(tmid) || tc.hitsClear(tc.mapToItem(null, 4, 19))) bad.push("waiting clear: only a press on Clear counts");
        if (find(wtsheet, "waiting-apps-5").hitsClear(tmid) || find(wtsheet, "waiting-message-5").hitsClear(tmid)) bad.push("waiting: only the clear look has a key");
        var tn = [1, 5, 120].map(i => find(find(wtsheet, "waiting-apps-" + i), "waitingCount").text + "/" + find(wtsheet, "waiting-apps-" + i).apps.length).join(" ");
        if (tn !== "1/1 5/3 99+/3") bad.push("waiting apps: counts and icons " + tn);
        var tm = find(wtsheet, "waiting-message-5");
        if (find(tm, "waitingWho").text !== "Ada" || find(tm, "waitingMore").text !== "+4" || find(find(wtsheet, "waiting-message-1"), "waitingMore").visible) bad.push("waiting message: the newest and the rest");
        if (find(wtsheet, "waiting-message-120").implicitWidth > 260) bad.push("waiting: a long message must not stretch the island");
        tc.items = []; if (find(tc, "waitingText").text !== "5 waiting") bad.push("waiting: the words stay while it fades");
        if (Quickshell.env("SHOT")) wtsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/waiting.png"));
        var wb = find(asheet, "awake-button-42"), wk = find(wb, "awakeOff"), wmid = wk.mapToItem(null, wk.width / 2, wk.height / 2);
        if (!wb.hitsOff(wmid) || wb.hitsOff(wb.mapToItem(null, 4, 19))) bad.push("awake button: only a press on Turn off counts");
        if (find(asheet, "awake-cup-42").hitsOff(wmid)) bad.push("awake cup: nothing to press");
        if (find(wb, "awakeText").text !== "42 min left" || find(find(asheet, "awake-button-0"), "awakeText").text !== "Staying awake") bad.push("awake: the words");
        var wc = find(asheet, "awake-cup-0"), wd = find(asheet, "awake-cup-6");
        if (find(wc, "awakeLeft").visible || !find(wd, "awakeLeft").visible) bad.push("awake cup: the time only with an end");
        if (!(find(wd, "awakeCupLevel").height < find(wc, "awakeCupLevel").height * 0.2)) bad.push("awake cup: it empties");
        if (texts(find(asheet, "awake-ring-42"), []).join("|").indexOf("till 23:30") < 0) bad.push("awake ring: the end");
        if (Quickshell.env("SHOT")) asheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/awake.png"));
        var db = find(dsheet, "dnd-button-0"), dk = find(db, "dndOff"), dmid = dk.mapToItem(null, dk.width / 2, dk.height / 2);
        if (!db.hitsOff(dmid) || db.hitsOff(db.mapToItem(null, 4, 19))) bad.push("dnd button: only a press on Turn off counts");
        var ds = find(dsheet, "dnd-switch-3"), dt = find(ds, "dndSwitch");
        if (!ds.hitsOff(dt.mapToItem(null, dt.width / 2, dt.height / 2))) bad.push("dnd switch: a press on the switch turns it off");
        if (find(dsheet, "dnd-sky-0").hitsOff(dmid) || find(dsheet, "dnd-bell-0").hitsOff(dmid)) bad.push("dnd sky and bell: nothing to press");
        if (find(db, "dndText").text !== "Do Not Disturb" || find(ds, "dndText").text !== "3 waiting") bad.push("dnd: the words");
        if (texts(find(dsheet, "dnd-sky-3"), []).join("|").indexOf("22|:|41") < 0) bad.push("dnd sky: the clock");
        if (find(dsheet, "dnd-sky-3").implicitWidth !== find(dsheet, "dnd-sky-0").implicitWidth) bad.push("dnd sky: a new light must not resize the island");
        if (find(find(dsheet, "dnd-bell-3"), "dndCount").text !== "3" || find(find(dsheet, "dnd-bell-0"), "dndCount").visible) bad.push("dnd bell: the count");
        if (Quickshell.env("SHOT")) dsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/dnd.png"));
        var mm = find(mcsheet, "mc-mute-0"), mkey = find(mm, "micMute"), mmid = mkey.mapToItem(null, mkey.width / 2, mkey.height / 2);
        if (!mm.hitsMute(mmid) || mm.hitsMute(mm.mapToItem(null, 4, 19))) bad.push("mute: only a press on the key counts");
        if (find(mcsheet, "mc-who-0").hitsMute(mmid)) bad.push("who: has no Mute key");
        if (find(mm, "micMuteText").text !== "Mute" || find(find(mcsheet, "mc-mute-2"), "micMuteText").text !== "Unmute") bad.push("mute: Mute, then Unmute");
        if (find(find(mcsheet, "mc-who-0"), "camLens").visible || !find(find(mcsheet, "mc-who-1"), "camLens").visible) bad.push("who: the lens only with the camera");
        if (find(find(mcsheet, "mc-who-0"), "micCamApp").text !== "Discord") bad.push("who: the app");
        if (find(find(mcsheet, "mc-badges-0"), "camBadge").visible || !find(find(mcsheet, "mc-badges-1"), "camBadge").visible || !find(find(mcsheet, "mc-badges-1"), "micBadge").visible) bad.push("badges: one for each");
        if (find(find(mcsheet, "mc-capsule-2"), "capsuleMic").text !== "\u{f036d}") bad.push("capsule: a crossed mic when muted");
        if (Quickshell.env("SHOT")) mcsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/miccam.png"));
        var rstop = find(rsheet, "rec-stop"), rkey = find(rstop, "recordStop"), rmid = rkey.mapToItem(null, rkey.width / 2, rkey.height / 2), rt = find(rstop, "recordTime").mapToItem(null, 4, 8);
        if (find(rstop, "recordTime").text !== "2:14" || !rkey.visible) bad.push("record stop: the time and the key");
        if (!rstop.hitsStop(rmid) || rstop.hitsStop(rt)) bad.push("record stop: only a press on the key counts");
        if (find(rsheet, "rec-dot").hitsStop(rmid)) bad.push("record dot: has no Stop key");
        if (texts(find(rsheet, "rec-chip"), []).join("|").indexOf("21|:|10") < 0 || find(find(rsheet, "rec-chip"), "recordChipTime").text !== "2:14") bad.push("record chip: the clock and the time");
        if (find(find(rsheet, "rec-camcorder"), "recordTape").text !== "00:02:14") bad.push("record camcorder: the counter");
        var rb = find(rsheet, "rec-beside");
        if (rb.face !== "beside" || !find(rb, "recordBeside").visible || find(rb, "recordStop").visible || find(rb, "recordTime").visible || texts(rb, []).join("|").indexOf("21|:|10") < 0 || rb.hitsStop(rmid)) bad.push("recording with music: only the time and a dot");
        if (Quickshell.env("SHOT")) rsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/record.png"));
        var hchip = find(hsheet, "heat-chip-86");
        if (texts(hchip, []).join("|").indexOf("20|:|59") < 0 || find(hchip, "heatChipText").text !== "86°" || String(find(hchip, "heatChip").color) !== "#ffa94d") bad.push("heat chip: the clock and an amber 86");
        if (String(find(find(hsheet, "heat-chip-97"), "heatChip").color) !== "#ff6b6b") bad.push("heat chip: red at 97");
        if (find(find(hsheet, "heat-gauge-97"), "heatWord").text !== "too hot" || Math.abs(find(find(hsheet, "heat-gauge-86"), "heatGauge").fill - 0.72) > 0.02) bad.push("heat gauge");
        if (find(find(hsheet, "heat-embers-86"), "heatSmall").text !== "86°" || !find(hsheet, "hback-embers-86").visible) bad.push("heat embers");
        if (find(find(hsheet, "heat-fan-86"), "heatWord").text !== "fan 3600" || find(find(hsheet, "heat-fan-86"), "heatFan").rotation === 0) bad.push("heat fan: its speed, turning");
        if (Quickshell.env("SHOT")) hsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/heat.png"));
        var lr = find(csheet, "chg-ring-18");
        if (lr.mode !== "low" || String(find(lr, "chargeRingText").color) !== "#ffa94d" || find(lr, "chargeRingText").text !== "18%") bad.push("low ring: amber 18%");
        if (texts(lr, []).join("|").indexOf("plug in soon") < 0) bad.push("low ring: plug in soon");
        if (String(find(find(csheet, "chg-time-6"), "chargeTimeLevel").color) === "#ff6b6b" || find(find(csheet, "chg-time-6"), "chargeTimeLeft").text !== "48 min left") bad.push("low time: the time left");
        var lb = find(find(csheet, "chg-bolt-6"), "lowBattery");
        if (!lb.visible || lb.width <= lb.height || String(lb.fillColor) !== "#ff6b6b" || find(find(csheet, "chg-bolt-6"), "chargeBolt").visible) bad.push("low bolt: a red battery lying down at 6%");
        if (find(find(csheet, "chg-bolt-74"), "lowBattery").visible || !find(find(csheet, "chg-bolt-74"), "chargeBolt").visible) bad.push("charging bolt: keeps its bolt");
        if (Quickshell.env("SHOT")) csheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/charge.png"));
        if (Quickshell.env("SHOT")) gsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/meeting.png"));
        if (Quickshell.env("SHOT")) psheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/pomodoro.png"));
        if (Quickshell.env("SHOT")) wsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/stopwatch.png"));
        if (Quickshell.env("SHOT")) tsheet.grabToImage(r => r.saveToFile(Quickshell.env("SHOT") + "/timer.png"));
        var d = Quickshell.env("SHOT"); if (d) { sheet.grabToImage(r => r.saveToFile(d + "/rest.png")); msheet.grabToImage(r => r.saveToFile(d + "/music.png")) }
        root.r0 = find(find(find(msheet, "music-clock"), "musicDisc"), "musicSpin").rotation;
        root.s0 = find(find(find(msheet, "music-song"), "musicCover"), "musicSpin").rotation;
        if (texts(find(msheet, "music-clock"), []).join("|").indexOf("15|:|07") < 0) bad.push("music clock: no time");
        if (texts(find(msheet, "music-song"), []).join("|").indexOf("Blinding Lights|The Weeknd") < 0) bad.push("music song: no title and artist");
        if (texts(find(msheet, "music-record"), []).join("|").indexOf("Blinding Lights") < 0) bad.push("music record: no title");
    } }
    property real r0: 0
    property real s0: 0
    Timer { interval: 2300; running: true; onTriggered: {
        var r1 = find(find(find(msheet, "music-clock"), "musicDisc"), "musicSpin").rotation;
        if (Math.abs(r1 - root.r0) < 5) bad.push("the disc does not spin while playing: " + root.r0 + " -> " + r1);
        var s1 = find(find(find(msheet, "music-song"), "musicCover"), "musicSpin").rotation;
        if (s1 !== root.s0 || s1 !== 0) bad.push("the square cover turns: " + s1);
    } }
    Timer { interval: 2700; running: true; onTriggered: { console.log("RESULT NOTCHREST " + (root.bad.length ? root.bad.join("; ") : "ok")); Qt.quit() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchrest/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
printf '%s\n' "$log" | grep -q 'RESULT NOTCHREST ok' || { printf '%s\n' "$log" | grep 'RESULT NOTCHREST' || printf '%s\n' "$log" | tail -20; fail=1; }
p="$qs_root/qi/rosa/overlays/IslandPill.qml"
grep -qF 'YEMI-Shell: resting face' "$p" && grep -qF 'pill.restShown ? restFace.implicitWidth' "$p" && grep -qF 'NotchRest.RestFace' "$p" \
  && grep -qF 'pill.musicShown ? musicFace.implicitWidth' "$p" && grep -qF 'NotchRest.MusicFace' "$p" \
  && grep -qF 'pill.timerShown ? timerFace.implicitWidth' "$p" && grep -qF 'NotchRest.TimerBack' "$qs_root/qi/rosa/overlays/IslandWindow.qml" && ! grep -qF 'NotchRest.TimerBack' "$p" \
  && grep -qF 'YEMI-Shell: timer on the island' "$qs_root/qi/rosa/overlays/Island.qml" \
  && grep -qF 'pill.stopwatchShown ? stopwatchFace.implicitWidth' "$p" && grep -qF 'NotchRest.StopwatchFace' "$p" \
  && grep -qF 'YEMI-Shell: stopwatch on the island' "$qs_root/qi/rosa/overlays/Island.qml" \
  && grep -qF 'pill.pomoShown ? pomodoroFace.implicitWidth' "$p" && grep -qF 'NotchRest.PomodoroFace' "$p" \
  && grep -qF 'pill.meetingShown ? meetingFace.implicitWidth' "$p" && grep -qF 'NotchRest.MeetingFace' "$p" \
  && grep -qF '(pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth' "$p" && grep -qF 'pill.hotShown ? heatFace.implicitWidth' "$p" && grep -qF 'pill.recordShown ? recordFace.implicitWidth' "$p" && grep -qF 'onWaitingShownChanged: Native.Waiting.onIsland(pill.waitingShown)' "$p" && grep -qF 'NotchRest.RecordFace' "$p" && grep -qF 'NotchRest.MicCamFace' "$p" && grep -qF 'NotchRest.DndFace' "$p" && grep -qF 'pill.dndShown ? dndFace.implicitWidth' "$p" && grep -qF 'NotchRest.AwakeFace' "$p" && grep -qF 'NotchRest.ProgressFace' "$p" && grep -qF 'NotchRest.WaitingFace' "$p" && grep -qF 'pill.waitingShown ? waitingFace.implicitWidth' "$p" && grep -qF 'pill.hitsWaitingClear(point.scenePosition)' "$qs_root/qi/rosa/overlays/IslandWindow.qml" && grep -qF 'pill.progressShown ? progressFace.implicitWidth' "$p" && grep -qF 'pill.awakeShown ? awakeFace.implicitWidth' "$p" && grep -qF 'pill.micCamShown ? micCamFace.implicitWidth' "$p" && grep -qF 'eventData.supported && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown' "$p" && grep -qF 'NotchRest.HeatFace' "$p" && grep -qF 'NotchRest.ChargeFace' "$p" \
  && grep -qF 'NotchRest.ChargeBack' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'YEMI-Shell: meeting on the island' "$qs_root/qi/rosa/overlays/Island.qml" \
  && grep -qF 'YEMI-Shell: the meeting face joins' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF '(win.restMusic || win.restTimer || win.restPomo || win.restMeeting || win.restCharge || win.restHot || win.restRecord || win.restMicCam || win.restDnd || win.restAwake || win.restProgress || win.restWaiting || pill.netHeld)' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'YEMI-Shell: stopwatch follows its own setting' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'YEMI-Shell: privacy dot outside' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'win.hub.kind !== "media" || win.besideMusic)' "$qs_root/qi/rosa/overlays/IslandWindow.qml" && grep -qF 'const goes=hub.tapGoes()' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF 'Timers.anyRunning && root.timerAside)' "$qs_root/qi/rosa/overlays/Island.qml" && grep -qF '(pill.recDot ? 28 : 0)' "$p" \
  && grep -qF 'YEMI-Shell: music glow' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  && grep -qF '(win.restMusic || win.restTimer || win.restPomo || win.restMeeting || win.restCharge || win.restHot || win.restRecord || win.restMicCam || win.restDnd || win.restAwake || win.restProgress || win.restWaiting || pill.netHeld) ? Math.max(IslandConfig.s("pillHeight"), 38)' "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  || { echo "rosa's pill is not patched for the resting face (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchrest" || { echo "FAIL notchrest"; exit 1; }
