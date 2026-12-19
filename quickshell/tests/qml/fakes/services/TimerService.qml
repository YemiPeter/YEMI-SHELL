pragma Singleton
import QtQuick
import Quickshell
// Test fake of services/TimerService.qml (the pomodoro): same state names; start,
// pause (toggles), reset and skip only record and move the state.
Singleton {
    readonly property int focusTime: 1500
    readonly property int breakTime: 300
    readonly property int longBreakTime: 900
    readonly property int cyclesBeforeLongBreak: 4
    property bool pomodoroRunning: false
    property bool pomodoroPaused: false
    property string currentPhase: "focus"
    property int completedCycles: 0
    property int remainingSeconds: 0
    property string lastAction: ""
    function start() { lastAction = "start"; currentPhase = "focus"; remainingSeconds = focusTime; pomodoroRunning = true; pomodoroPaused = false; }
    function pause() { lastAction = "pause"; if (pomodoroRunning) pomodoroPaused = !pomodoroPaused; }
    function reset() { lastAction = "reset"; pomodoroRunning = false; pomodoroPaused = false; currentPhase = "focus"; completedCycles = 0; remainingSeconds = 0; }
    function skip() { lastAction = "skip"; if (pomodoroRunning) { completedCycles++; currentPhase = "break"; remainingSeconds = breakTime; } }
}
