// YEMI-Shell: the small tools behind the Extensions icons (owner, 2026-12-25), each on the lifted card under
// the row: a big readout on the left (the time, the colour, the answer), its keys and choices on the right.
// They drive the shell's own services (capture, pomodoro, timer, stopwatch, keep awake, notes, night light,
// Do Not Disturb); the calculator asks qalc. Words and sums in extensions.js.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../../../singletons" as QsSingletons
import "extensions.js" as X

Item {
    id: tools
    property string key: ""
    property real u: 1
    property color accent: "white"
    signal closeIsland()

    Loader {
        anchors.fill: parent
        sourceComponent: ({ record: record, color: colorTool, text: textTool, pomodoro: pomodoro, timer: timer,
                            stopwatch: stopwatch, awake: awake, calc: calc, notes: notes, night: night, dnd: dnd })[tools.key] || null
    }

    // ── shared pieces ─────────────────────────────────────────────
    component Big: Text {
        Layout.fillWidth: true
        color: ST.C.text
        font.pixelSize: ST.T.d3 * tools.u; font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
        elide: Text.ElideRight
    }
    component Sub: Text {
        Layout.fillWidth: true
        color: ST.C.textDim
        font.pixelSize: ST.T.md * tools.u
        elide: Text.ElideRight
    }
    component Title: Text {
        Layout.fillWidth: true
        color: ST.C.text
        font.pixelSize: ST.T.xl * tools.u; font.weight: Font.DemiBold
    }
    component Key: NW.RaisedKey { size: 40 * tools.u; accent: tools.accent
        implicitWidth: size; implicitHeight: size; Layout.preferredWidth: size; Layout.preferredHeight: size }
    component Pill: Chip { u: tools.u; accent: tools.accent }
    // Left words, right keys: the layout every tool shares.
    component Pane: RowLayout {
        anchors.fill: parent
        spacing: 16 * tools.u
    }

    function copy(text) { if (text) Quickshell.execDetached(["wl-copy", "--", String(text)]) }

    // ── Screen record ─────────────────────────────────────────────
    Component { id: record; Pane {
        objectName: "extTool-record"
        ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
            Title { text: CaptureState.recording ? "Recording" : "Screen record" }
            Big { text: CaptureState.recording ? CaptureState.recordTime : "0:00"; color: CaptureState.recording ? ST.C.bad : ST.C.text }
            Sub { text: CaptureState.recording ? "Tap stop to save it to your Videos" : "Pick an area or a screen, then it records" }
        }
        Key { objectName: "extRecordKey"; size: 56 * tools.u; accent: ST.C.bad
              glyph: CaptureState.recording ? "\u{f04db}" : "\u{f044a}"
              onPressed: { if (CaptureState.recording) CaptureState.send({ action: "stopRecord" }); else { tools.closeIsland(); CaptureState.launch("record") } } }
    } }

    // ── Colour picker ─────────────────────────────────────────────
    Component { id: colorTool; Pane {
        objectName: "extTool-color"
        Rectangle { Layout.preferredWidth: 84 * tools.u; Layout.preferredHeight: 84 * tools.u; radius: ST.R.well * tools.u
            color: CaptureState.pickedColor || ST.C.well; border.width: 1; border.color: "#26ffffff"
            Sub { anchors.centerIn: parent; visible: !CaptureState.pickedColor; text: "None yet" } }
        ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
            Title { text: "Colour picker" }
            Big { text: CaptureState.pickedColor ? String(CaptureState.pickedColor).toUpperCase() : "No colour yet"; font.pixelSize: (CaptureState.pickedColor ? ST.T.d2 : ST.T.d1) * tools.u }
            Sub { text: CaptureState.pickedColor ? "Copied. Tap the code to copy it again" : "Click any pixel on screen to copy its colour" }
            TapHandler { onTapped: tools.copy(CaptureState.pickedColor) }
        }
        Key { objectName: "extPickKey"; size: 56 * tools.u; glyph: "\u{f020a}"
              onPressed: { tools.closeIsland(); CaptureState.launch("color") } }
    } }

    // ── Text grab ─────────────────────────────────────────────────
    Component { id: textTool; Pane {
        objectName: "extTool-text"
        id: textPane
        readonly property string last: CaptureState.textHistory.length ? CaptureState.textHistory[0] : ""
        ColumnLayout { Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6 * tools.u
            Title { text: "Text grab" }
            Rectangle { Layout.fillWidth: true; Layout.fillHeight: true; radius: ST.R.well * tools.u; color: ST.C.well
                Text { anchors.fill: parent; anchors.margins: 10 * tools.u
                       text: textPane.last || "Select part of the screen and its words are copied."
                       color: textPane.last ? ST.C.text : ST.C.textDim
                       wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 3
                       font.pixelSize: ST.T.md * tools.u } }
        }
        ColumnLayout { spacing: 10 * tools.u
            Key { objectName: "extGrabKey"; size: 56 * tools.u; glyph: "\u{f113a}"   // OCR
                  onPressed: { tools.closeIsland(); CaptureState.open("ocrReview") } }
            Key { size: 36 * tools.u; filled: false; glyph: "\u{f018f}"; Layout.alignment: Qt.AlignHCenter
                  visible: !!textPane.last; onPressed: tools.copy(textPane.last) }
        }
    } }

    // ── Pomodoro ──────────────────────────────────────────────────
    Component { id: pomodoro; Pane {
        objectName: "extTool-pomodoro"
        ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
            Title { text: "Pomodoro" }
            Big { objectName: "extPomodoroTime"; text: X.clock(PomodoroState.remainingMs) }
            Sub { text: X.pomodoroLine(PomodoroState.phase, PomodoroState.cyclesCompleted, PomodoroState.running || !PomodoroState.t.pomodoroRunning) }
        }
        Key { size: 36 * tools.u; filled: false; glyph: "\u{f0709}"; onPressed: PomodoroState.reset() }
        Key { size: 36 * tools.u; filled: false; glyph: "\u{f04ad}"; onPressed: PomodoroState.skip() }
        Key { objectName: "extPomodoroKey"; size: 56 * tools.u
              glyph: PomodoroState.running ? "\u{f03e4}" : "\u{f040a}"
              onPressed: PomodoroState.running ? PomodoroState.pause() : PomodoroState.start() }
    } }

    // ── Timer ─────────────────────────────────────────────────────
    Component { id: timer; Pane {
        objectName: "extTool-timer"
        id: timerPane
        readonly property bool set: TimerState.running || TimerState.firing || TimerState.remainingAtPauseMs > 0
        ColumnLayout { Layout.fillWidth: true; spacing: 6 * tools.u
            RowLayout { spacing: 10 * tools.u
                Big { objectName: "extTimerTime"; text: TimerState.firing ? "Done" : X.clock(TimerState.remainingMs); font.pixelSize: ST.T.d2 * tools.u }
                Sub { text: TimerState.firing ? "Time is up" : TimerState.running ? "Running" : timerPane.set ? "Paused" : "Pick a time" }
            }
            Flow { Layout.fillWidth: true; spacing: 8 * tools.u
                Repeater { model: X.TIMER_PRESETS
                    Pill { required property int modelData; text: modelData + " min"
                           lit: TimerState.totalMs === modelData * 60000 && (TimerState.running || TimerState.remainingAtPauseMs > 0)
                           onPressed: TimerState.start(modelData * 60000) } }
            }
        }
        Key { size: 36 * tools.u; filled: false; glyph: "\u{f0156}"; visible: timerPane.set
              onPressed: TimerState.firing ? TimerState.dismissFiring() : TimerState.cancel() }
        Key { objectName: "extTimerKey"; size: 56 * tools.u; visible: timerPane.set && !TimerState.firing
              glyph: TimerState.running ? "\u{f03e4}" : "\u{f040a}"
              onPressed: TimerState.running ? TimerState.pause() : TimerState.resume() }
    } }

    // ── Stopwatch ─────────────────────────────────────────────────
    Component { id: stopwatch; Pane {
        objectName: "extTool-stopwatch"
        ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
            Title { text: "Stopwatch" }
            Big { objectName: "extStopwatchTime"; text: X.stopwatch(StopwatchState.elapsedMs) }
            Sub { text: StopwatchState.running ? "Running" : StopwatchState.elapsedMs > 0 ? "Stopped" : "Ready" }
        }
        Key { size: 36 * tools.u; filled: false; glyph: "\u{f0709}"; onPressed: StopwatchState.reset() }
        Key { objectName: "extStopwatchKey"; size: 56 * tools.u
              glyph: StopwatchState.running ? "\u{f03e4}" : "\u{f040a}"
              onPressed: StopwatchState.toggle() }
    } }

    // ── Stay awake ────────────────────────────────────────────────
    Component { id: awake; Pane {
        objectName: "extTool-awake"
        ColumnLayout { Layout.fillWidth: true; spacing: 6 * tools.u
            Title { text: "Stay awake" }
            Sub { text: X.awakeState(KeepAwake.enabled, KeepAwake.remainingMinutes); color: KeepAwake.enabled ? ST.C.text : ST.C.textDim
                  font.pixelSize: ST.T.lg * tools.u }
            Flow { Layout.fillWidth: true; spacing: 8 * tools.u
                Repeater { model: X.AWAKE_PRESETS
                    Pill { required property int modelData; text: X.awakeLabel(modelData)
                           onPressed: KeepAwake.start(modelData) } }
            }
        }
        Key { objectName: "extAwakeKey"; size: 56 * tools.u; filled: KeepAwake.enabled; glyph: "\u{f0176}"   // coffee
              onPressed: KeepAwake.enabled ? KeepAwake.stop() : KeepAwake.start(-1) }
    } }

    // ── Calculator ────────────────────────────────────────────────
    Component { id: calc; Pane {
        id: calcPane
        objectName: "extTool-calc"
        property string answer: ""
        Process {
            id: qalc
            stdout: StdioCollector { onStreamFinished: calcPane.answer = X.calcAnswer(this.text) }
        }
        function ask(t) { var s = X.calcInput(t); if (!s) { answer = ""; return } qalc.running = false; qalc.command = ["qalc", "-t", s]; qalc.running = true }
        ColumnLayout { Layout.fillWidth: true; spacing: 6 * tools.u
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 40 * tools.u; radius: ST.R.well * tools.u; color: ST.C.well
                TextField { id: sum; objectName: "extCalcInput"; anchors.fill: parent; anchors.leftMargin: 12 * tools.u
                    background: null; color: ST.C.text; font.pixelSize: ST.T.xl * tools.u
                    placeholderText: "Type a sum, like 12% of 340"; placeholderTextColor: ST.C.textFaint
                    onTextEdited: calcDelay.restart()
                    onAccepted: tools.copy(calcPane.answer)
                    Component.onCompleted: forceActiveFocus() }
                Timer { id: calcDelay; interval: 250; onTriggered: calcPane.ask(sum.text) } }
            Big { objectName: "extCalcAnswer"; Layout.fillWidth: true; text: calcPane.answer ? "= " + calcPane.answer : " "; font.pixelSize: ST.T.d2 * tools.u }
        }
        Key { size: 40 * tools.u; filled: false; glyph: "\u{f018f}"; visible: !!calcPane.answer; onPressed: tools.copy(calcPane.answer) }
    } }

    // ── Notes ─────────────────────────────────────────────────────
    Component { id: notes; Pane {
        objectName: "extTool-notes"
        ColumnLayout { Layout.fillWidth: true; Layout.fillHeight: true; spacing: 6 * tools.u
            Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 36 * tools.u; radius: ST.R.well * tools.u; color: ST.C.well
                TextField { id: noteField; objectName: "extNoteInput"; anchors.fill: parent; anchors.leftMargin: 12 * tools.u
                    background: null; color: ST.C.text; font.pixelSize: ST.T.lg * tools.u
                    placeholderText: "New note, then Enter"; placeholderTextColor: ST.C.textFaint
                    onAccepted: { NotesState.addNote(text); text = "" }
                    Component.onCompleted: forceActiveFocus() } }
            Repeater { model: NotesState.notes.slice(0, 2)
                RowLayout { required property var modelData; Layout.fillWidth: true; spacing: 8 * tools.u
                    Text { Layout.fillWidth: true; text: X.noteLine(modelData.text); color: ST.C.text; elide: Text.ElideRight; font.pixelSize: ST.T.md * tools.u }
                    NW.RaisedKey { size: 22 * tools.u; filled: false; glyph: "\u{f0156}"; onPressed: NotesState.removeNote(modelData.id) } } }
            Sub { visible: NotesState.notes.length === 0; text: "No notes yet" }
            Item { Layout.fillHeight: true }
        }
    } }

    // ── Night light ───────────────────────────────────────────────
    Component { id: night; Pane {
        objectName: "extTool-night"
        ColumnLayout { Layout.fillWidth: true; spacing: 6 * tools.u
            Title { text: "Night light" }
            Sub { text: NightShift.enabled ? "On · " + NightShift.temperature + " K" : "Off"; color: NightShift.enabled ? ST.C.text : ST.C.textDim; font.pixelSize: ST.T.lg * tools.u }
            Row { spacing: 8 * tools.u
                Repeater { model: X.WARMTH
                    Pill { required property var modelData; required property int index; text: modelData.label
                           lit: NightShift.enabled && X.nearestWarmth(NightShift.temperature) === index
                           onPressed: { NightShift.setTemperature(modelData.k); if (!NightShift.enabled) NightShift.toggle() } } }
            }
        }
        Key { objectName: "extNightKey"; size: 56 * tools.u; filled: NightShift.enabled; glyph: "\u{f0594}"   // weather-night
              onPressed: NightShift.toggle() }
    } }

    // ── Do not disturb ────────────────────────────────────────────
    Component { id: dnd; Pane {
        objectName: "extTool-dnd"
        id: dndPane
        readonly property bool on: QsSingletons.Flags.dnd === true
        ColumnLayout { Layout.fillWidth: true; spacing: 4 * tools.u
            Title { text: "Do not disturb" }
            Sub { text: dndPane.on ? "On · notifications stay quiet" : "Off · notifications pop up"; color: dndPane.on ? ST.C.text : ST.C.textDim; font.pixelSize: ST.T.lg * tools.u }
        }
        Key { objectName: "extDndKey"; size: 56 * tools.u; filled: dndPane.on; glyph: dndPane.on ? "\u{f009b}" : "\u{f009a}"   // bell-off / bell
              onPressed: QsSingletons.Flags.dnd = !QsSingletons.Flags.dnd }
    } }
}
