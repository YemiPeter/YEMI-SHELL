pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's PomodoroState API on top of the
// shell's own pomodoro (services/TimerService.qml: same notifications, same IPC
// "timer" target, same state as the pill). Their "work" phase is our "focus".
import QtQuick
import Quickshell
import "../../services" as QsServices

Singleton {
    id: root

    readonly property var t: QsServices.TimerService

    readonly property int workMinutes: Math.round(t.focusTime / 60)
    readonly property int breakMinutes: Math.round(t.breakTime / 60)
    readonly property int longBreakMinutes: Math.round(t.longBreakTime / 60)
    readonly property int cyclesBeforeLongBreak: t.cyclesBeforeLongBreak
    readonly property bool running: t.pomodoroRunning && !t.pomodoroPaused
    readonly property string phase: t.currentPhase === "focus" ? "work" : t.currentPhase
    readonly property int cyclesCompleted: t.completedCycles
    readonly property double remainingMs: (t.pomodoroRunning ? t.remainingSeconds : root._phaseDurationMs("work") / 1000) * 1000
    readonly property double remainingAtPauseMs: remainingMs
    readonly property double endsAtMs: running ? Date.now() + remainingMs : 0

    function _phaseDurationMs(p) {
        if (p === "work") return t.focusTime * 1000
        if (p === "longBreak") return t.longBreakTime * 1000
        return t.breakTime * 1000
    }
    function start() {
        if (!t.pomodoroRunning) t.start()
        else if (t.pomodoroPaused) t.pause()   // our pause() toggles: resume
    }
    function pause() { if (t.pomodoroRunning && !t.pomodoroPaused) t.pause() }
    function reset() { t.reset() }
    function skip() { t.skip() }
}
