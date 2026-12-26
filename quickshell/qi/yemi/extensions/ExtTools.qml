// YEMI-Shell: the small tools behind the Extensions icons (owner, 2026-12-25), each on the lifted card under
// the row: a big readout on the left (the time, the colour, the answer), its keys and choices on the right.
// They drive the shell's own services (pomodoro, timer, stopwatch, notes, night light, Do Not Disturb); the
// capture tools use the native tools through services/QuickTools.qml (no overlay of their own, 2026-12-26); the
// calculator asks qalc. Words and sums in extensions.js.
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.qi.services
import qs.qi.rosa.services
import "../../../services" as QsServices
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
                            stopwatch: stopwatch, calc: calc, notes: notes, night: night, dnd: dnd })[tools.key] || null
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

    // a raised round key with its word under it (the capture and clock tools)
    component Labelled: Item {
        id: lk
        property string glyph; property string word; property bool filled: false; property color tint: tools.accent; property real s: 40; property bool on: true
        signal pressed()
        implicitWidth: Math.max(s, 48) * tools.u; implicitHeight: (s + 16) * tools.u
        Layout.preferredWidth: implicitWidth; Layout.preferredHeight: implicitHeight
        opacity: on ? 1 : 0.35
        NW.RaisedKey { anchors.horizontalCenter: parent.horizontalCenter; size: lk.s * tools.u; filled: lk.filled; accent: lk.tint; glyph: lk.glyph; active: lk.on; onPressed: lk.pressed() }
        Text { y: (lk.s + 3) * tools.u; anchors.horizontalCenter: parent.horizontalCenter; text: lk.word; color: ST.C.textDim; font.pixelSize: ST.T.xs * tools.u }
    }
    // − value + : one Pomodoro length
    component Stepper: Rectangle {
        id: st
        property string word; property string value; signal down(); signal up()
        implicitWidth: 118 * tools.u; implicitHeight: 52 * tools.u
        radius: ST.R.well * tools.u; color: ST.C.well
        Text { x: 10 * tools.u; y: 6 * tools.u; text: st.word; color: ST.C.textDim; font.pixelSize: ST.T.xs * tools.u }
        Text { x: 10 * tools.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 6 * tools.u; text: st.value; color: ST.C.text
               font.pixelSize: ST.T.xl * tools.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 } }
        Row { anchors.right: parent.right; anchors.rightMargin: 6 * tools.u; anchors.verticalCenter: parent.verticalCenter; spacing: 4 * tools.u
            NW.RaisedKey { size: 22 * tools.u; filled: false; glyph: "\u{f0374}"; onPressed: st.down() }
            NW.RaisedKey { size: 22 * tools.u; filled: false; glyph: "\u{f0415}"; onPressed: st.up() } }
    }

    // ── Screen record: the native tools, no overlay of its own ────
    Component { id: record; ColumnLayout {
        id: recPane
        objectName: "extTool-record"
        anchors.fill: parent; spacing: 8 * tools.u
        readonly property bool on: Recorder.active
        RowLayout { Layout.fillWidth: true; spacing: 16 * tools.u
            ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
                Big { objectName: "extRecordTime"; text: recPane.on ? Recorder.clock : "0:00"; color: recPane.on ? ST.C.bad : ST.C.text }
                Sub { text: recPane.on ? "Recording · the red dot on the island shows it too"
                          : QsServices.QuickTools.lastRecording ? "Last: " + X.fileTitle(QsServices.QuickTools.lastRecording)
                          : "Drag an area, or record the whole screen" }
            }
            Labelled { objectName: "extRecordArea"; visible: !recPane.on; glyph: "\u{f0489}"; word: "Area"; s: 48; filled: true; tint: ST.C.bad
                       onPressed: { tools.closeIsland(); QsServices.QuickTools.record("area") } }
            Labelled { objectName: "extRecordScreen"; visible: !recPane.on; glyph: "\u{f0379}"; word: "Screen"; s: 48; filled: true; tint: ST.C.bad
                       onPressed: { tools.closeIsland(); QsServices.QuickTools.record("screen") } }
            Labelled { objectName: "extRecordStop"; visible: recPane.on; glyph: "\u{f04db}"; word: "Stop"; s: 56; filled: true; tint: ST.C.bad
                       onPressed: QsServices.QuickTools.stopRecording() }
        }
        Row { spacing: 8 * tools.u
            Pill { objectName: "extRecordSound"; text: QsServices.QuickTools.recordSound ? "✓ With sound" : "With sound"; lit: QsServices.QuickTools.recordSound
                   onPressed: QsServices.QuickTools.recordSound = !QsServices.QuickTools.recordSound }
            Pill { text: "Play last"; visible: !!QsServices.QuickTools.lastRecording; onPressed: { tools.closeIsland(); QsServices.QuickTools.playLast() } }
            Pill { text: "Videos folder"; onPressed: { tools.closeIsland(); QsServices.QuickTools.openVideos() } }
        }
    } }

    // ── Colour picker: hyprpicker, one click ──────────────────────
    Component { id: colorTool; ColumnLayout {
        id: colPane
        objectName: "extTool-color"
        anchors.fill: parent; spacing: 8 * tools.u
        readonly property string c: QsServices.QuickTools.lastColor
        RowLayout { Layout.fillWidth: true; spacing: 16 * tools.u
            Rectangle { Layout.preferredWidth: 72 * tools.u; Layout.preferredHeight: 72 * tools.u; radius: ST.R.well * tools.u
                color: colPane.c || ST.C.well; border.width: 1; border.color: "#26ffffff"
                Sub { anchors.centerIn: parent; width: implicitWidth; visible: !colPane.c; text: "None" } }
            ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
                Big { objectName: "extColorCode"; text: colPane.c || "No colour yet"; font.pixelSize: (colPane.c ? ST.T.d2 : ST.T.d1) * tools.u
                      TapHandler { onTapped: QsServices.QuickTools.copy(parent.text) } }
                Sub { text: colPane.c ? "Copied. Tap a colour to copy it again" : "Click any pixel on screen; Esc cancels" }
            }
            Labelled { objectName: "extPickKey"; glyph: "\u{f020a}"; word: "Pick"; s: 52; filled: true
                       onPressed: { tools.closeIsland(); QsServices.QuickTools.pickColor() } }
        }
        Row {
            spacing: 6 * tools.u
            Repeater {
                model: QsServices.QuickTools.colors
                Rectangle { required property string modelData
                    width: 30 * tools.u; height: 30 * tools.u; radius: 8 * tools.u; color: modelData; border.width: 1; border.color: "#33ffffff"
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: QsServices.QuickTools.copy(modelData) } }
            }
            Sub { visible: QsServices.QuickTools.colors.length === 0; width: implicitWidth; text: "Your last colours show here" }
        }
    } }

    // ── Text grab: drag a box, its words are copied ───────────────
    Component { id: textTool; RowLayout {
        id: txtPane
        objectName: "extTool-text"
        anchors.fill: parent; spacing: 16 * tools.u
        readonly property string last: QsServices.QuickTools.lastText
        Rectangle { Layout.fillWidth: true; Layout.fillHeight: true; radius: ST.R.well * tools.u; color: ST.C.well
            Text { anchors.fill: parent; anchors.margins: 10 * tools.u
                   text: QsServices.QuickTools.grabError || txtPane.last || "Drag a box round any words on screen: they are read and copied. Esc cancels."
                   color: txtPane.last && !QsServices.QuickTools.grabError ? ST.C.text : ST.C.textDim
                   wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 6
                   font.pixelSize: ST.T.md * tools.u } }
        ColumnLayout { spacing: 6 * tools.u
            Labelled { objectName: "extGrabKey"; glyph: "\u{f113a}"; word: "Grab"; s: 52; filled: true
                       onPressed: { tools.closeIsland(); QsServices.QuickTools.grabText() } }
            Labelled { glyph: "\u{f018f}"; word: "Copy"; s: 34; on: !!txtPane.last; onPressed: QsServices.QuickTools.copy(txtPane.last) }
        }
    } }

    // ── Pomodoro: the owner's own lengths ─────────────────────────
    Component { id: pomodoro; ColumnLayout {
        id: pomoPane
        objectName: "extTool-pomodoro"
        anchors.fill: parent; spacing: 10 * tools.u
        readonly property var t: PomodoroState.t
        readonly property bool started: t.pomodoroRunning
        RowLayout { Layout.fillWidth: true; spacing: 12 * tools.u
            ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
                Big { objectName: "extPomodoroTime"; text: X.clock(PomodoroState.remainingMs); font.pixelSize: ST.T.d2 * tools.u }
                Sub { text: (pomoPane.started ? X.phaseName(PomodoroState.phase) : "Focus") + " · round " + (PomodoroState.cyclesCompleted % pomoPane.t.cyclesBeforeLongBreak + 1)
                          + " of " + pomoPane.t.cyclesBeforeLongBreak + (pomoPane.started && !PomodoroState.running ? " · paused" : "") }
                Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 6 * tools.u; radius: height / 2; color: ST.C.track
                    Rectangle { height: parent.height; radius: parent.radius; color: tools.accent
                        width: parent.width * (pomoPane.started ? X.progress(PomodoroState.remainingMs, pomoPane.t.phaseTime) : 0) } }
            }
            Labelled { glyph: "\u{f0709}"; word: "Reset"; s: 34; on: pomoPane.started; onPressed: PomodoroState.reset() }
            Labelled { glyph: "\u{f04ad}"; word: "Skip"; s: 34; on: pomoPane.started; onPressed: PomodoroState.skip() }
            Labelled { objectName: "extPomodoroKey"; glyph: PomodoroState.running ? "\u{f03e4}" : "\u{f040a}"; word: PomodoroState.running ? "Pause" : "Start"; s: 48; filled: true
                       onPressed: PomodoroState.running ? PomodoroState.pause() : PomodoroState.start() }
        }
        RowLayout { Layout.fillWidth: true; spacing: 8 * tools.u
            Stepper { objectName: "extPomoFocus"; Layout.fillWidth: true; word: "Focus"; value: QsSingletons.Flags.pomodoroFocus + " min"
                      onDown: QsSingletons.Flags.pomodoroFocus = X.stepValue(QsSingletons.Flags.pomodoroFocus, X.POMODORO.focus, -1)
                      onUp: QsSingletons.Flags.pomodoroFocus = X.stepValue(QsSingletons.Flags.pomodoroFocus, X.POMODORO.focus, 1) }
            Stepper { Layout.fillWidth: true; word: "Break"; value: QsSingletons.Flags.pomodoroBreak + " min"
                      onDown: QsSingletons.Flags.pomodoroBreak = X.stepValue(QsSingletons.Flags.pomodoroBreak, X.POMODORO.brk, -1)
                      onUp: QsSingletons.Flags.pomodoroBreak = X.stepValue(QsSingletons.Flags.pomodoroBreak, X.POMODORO.brk, 1) }
            Stepper { Layout.fillWidth: true; word: "Long break"; value: QsSingletons.Flags.pomodoroLongBreak + " min"
                      onDown: QsSingletons.Flags.pomodoroLongBreak = X.stepValue(QsSingletons.Flags.pomodoroLongBreak, X.POMODORO.longBrk, -1)
                      onUp: QsSingletons.Flags.pomodoroLongBreak = X.stepValue(QsSingletons.Flags.pomodoroLongBreak, X.POMODORO.longBrk, 1) }
            Stepper { Layout.fillWidth: true; word: "Rounds"; value: String(QsSingletons.Flags.pomodoroRounds)
                      onDown: QsSingletons.Flags.pomodoroRounds = X.stepValue(QsSingletons.Flags.pomodoroRounds, X.POMODORO.rounds, -1)
                      onUp: QsSingletons.Flags.pomodoroRounds = X.stepValue(QsSingletons.Flags.pomodoroRounds, X.POMODORO.rounds, 1) }
        }
    } }

    // ── Timer: any number of minutes ──────────────────────────────
    Component { id: timer; ColumnLayout {
        id: timerPane
        objectName: "extTool-timer"
        anchors.fill: parent; spacing: 8 * tools.u
        property int minutes: X.TIMER_DEFAULT
        readonly property bool set: TimerState.running || TimerState.firing || TimerState.remainingAtPauseMs > 0
        RowLayout { Layout.fillWidth: true; spacing: 12 * tools.u
            NW.RaisedKey { visible: !timerPane.set; size: 34 * tools.u; filled: false; glyph: "\u{f0374}"; onPressed: timerPane.minutes = X.timerMinutes(timerPane.minutes, -1) }
            ColumnLayout { Layout.fillWidth: true; spacing: 2 * tools.u
                Big { objectName: "extTimerTime"; font.pixelSize: ST.T.d2 * tools.u
                      text: TimerState.firing ? "Done" : timerPane.set ? X.clock(TimerState.remainingMs) : X.clock(timerPane.minutes * 60000) }
                Sub { text: TimerState.firing ? "Time is up" : TimerState.running ? "Running · " + X.minutesLabel(Math.round(TimerState.totalMs / 60000)) + " timer"
                          : timerPane.set ? "Paused" : "Set the minutes, then Start" }
                Rectangle { visible: timerPane.set; Layout.fillWidth: true; Layout.preferredHeight: 6 * tools.u; radius: height / 2; color: ST.C.track
                    Rectangle { height: parent.height; radius: parent.radius; color: tools.accent
                        width: parent.width * (TimerState.totalMs > 0 ? 1 - TimerState.remainingMs / TimerState.totalMs : 0) } }
            }
            NW.RaisedKey { visible: !timerPane.set; size: 34 * tools.u; filled: false; glyph: "\u{f0415}"; onPressed: timerPane.minutes = X.timerMinutes(timerPane.minutes, 1) }
            Labelled { visible: timerPane.set && !TimerState.firing; glyph: "\u{f0415}"; word: "+1 min"; s: 34
                       onPressed: { if (TimerState.running) TimerState.endsAtMs += 60000; else TimerState.remainingAtPauseMs += 60000; TimerState.totalMs += 60000 } }
            Labelled { visible: timerPane.set; glyph: "\u{f0156}"; word: TimerState.firing ? "Dismiss" : "Cancel"; s: 34
                       onPressed: TimerState.firing ? TimerState.dismissFiring() : TimerState.cancel() }
            Labelled { objectName: "extTimerKey"; visible: !TimerState.firing; s: 48; filled: true
                       glyph: TimerState.running ? "\u{f03e4}" : "\u{f040a}"
                       word: TimerState.running ? "Pause" : timerPane.set ? "Resume" : "Start"
                       onPressed: TimerState.running ? TimerState.pause() : timerPane.set ? TimerState.resume() : TimerState.start(timerPane.minutes * 60000) }
        }
        Flow { Layout.fillWidth: true; spacing: 8 * tools.u; visible: !timerPane.set
            Repeater { model: [1, 5, 10, 15, 25, 45, 60]
                Pill { required property int modelData; text: X.minutesLabel(modelData); lit: timerPane.minutes === modelData
                       onPressed: timerPane.minutes = modelData } }
        }
    } }

    // ── Stopwatch: with laps ──────────────────────────────────────
    Component { id: stopwatch; RowLayout {
        objectName: "extTool-stopwatch"
        anchors.fill: parent; spacing: 16 * tools.u
        ColumnLayout { Layout.fillWidth: true; Layout.fillHeight: true; spacing: 4 * tools.u
            Big { objectName: "extStopwatchTime"; text: X.stopwatch(StopwatchState.elapsedMs) }
            Sub { text: StopwatchState.running ? "Running" : StopwatchState.elapsedMs > 0 ? "Stopped" : "Ready" }
            Repeater {
                model: QsServices.QuickTools.laps.slice(0, 3)
                RowLayout { required property var modelData; Layout.fillWidth: true
                    Text { text: "Lap " + modelData.n; color: ST.C.textDim; font.pixelSize: ST.T.sm * tools.u }
                    Item { Layout.fillWidth: true }
                    Text { text: "+" + X.stopwatch(modelData.split); color: ST.C.textDim; font.pixelSize: ST.T.sm * tools.u; font.features: { "tnum": 1 } }
                    Text { text: X.stopwatch(modelData.at); color: ST.C.text; font.pixelSize: ST.T.sm * tools.u; font.features: { "tnum": 1 } } }
            }
            Item { Layout.fillHeight: true }
        }
        Labelled { objectName: "extLapKey"; glyph: "\u{f0954}"; word: "Lap"; s: 34; on: StopwatchState.running
                   onPressed: QsServices.QuickTools.laps = X.addLap(QsServices.QuickTools.laps, StopwatchState.elapsedMs) }
        Labelled { glyph: "\u{f0709}"; word: "Reset"; s: 34; on: StopwatchState.elapsedMs > 0
                   onPressed: { StopwatchState.reset(); QsServices.QuickTools.laps = [] } }
        Labelled { objectName: "extStopwatchKey"; s: 48; filled: true
                   glyph: StopwatchState.running ? "\u{f03e4}" : "\u{f040a}"; word: StopwatchState.running ? "Stop" : "Start"
                   onPressed: StopwatchState.toggle() }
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
            Sub { text: dndPane.on ? "On · notifications stay quiet" : "Off · notifications pop up"; color: dndPane.on ? ST.C.text : ST.C.textDim; font.pixelSize: ST.T.lg * tools.u }
        }
        Key { objectName: "extDndKey"; size: 56 * tools.u; filled: dndPane.on; glyph: dndPane.on ? "\u{f009b}" : "\u{f009a}"   // bell-off / bell
              onPressed: QsSingletons.Flags.dnd = !QsSingletons.Flags.dnd }
    } }
}
