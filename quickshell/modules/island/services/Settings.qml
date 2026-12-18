pragma Singleton

import QtQuick
import "../../../singletons" as QsSingletons

// The island's settings: latto's keys with latto's defaults, as constants.
// YEMI-Shell has one settings store (singletons/Flags.qml); a key moves there
// only when it gets a control in Settings. Changes from latto: agent activity
// off (not in this milestone), calendar on (the shell's own calendar).
QtObject {
    readonly property string fontFamily: ""
    // Glass: the island's fill is see-through and Hyprland's layer blur (the
    // `quickshell` namespace rule in hypr/modules/rules.lua) frosts what is
    // behind it. A real liquid-glass effect (C++) comes later.
    readonly property bool glass: QsSingletons.Flags.islandGlass !== false
    readonly property real glassOpacity: 0.55
    readonly property string accentColor: "#0a84ff"
    readonly property bool hoverToExpand: true
    readonly property bool hideInFullscreen: true
    readonly property bool mediaAlwaysShown: false
    readonly property int nowPlayingDuration: 4000
    readonly property bool claudeActivity: false
    readonly property bool agentActivity: false
    readonly property var agentColors: ({})
    readonly property int claudeInputDuration: 10000
    readonly property int pomodoroFocusMinutes: 25
    readonly property int pomodoroBreakMinutes: 5
    readonly property int pomodoroLongBreakMinutes: 15
    readonly property int pomodoroRounds: 4
    readonly property bool pomodoroDnd: true
    readonly property int nightLightTemperature: 4500
    readonly property var tabs: ["media", "notifications", "stats", "timers", "clipboard", "calendar", "overview", "settings"]
    readonly property bool notificationsEnabled: true
    readonly property int notificationDuration: 5000
    readonly property bool dndAllowCritical: true
    readonly property bool quietWhenFocused: true
    readonly property int lowBatteryPercent: 15
    readonly property int hudDuration: 1500
    readonly property int statsInterval: 2000
    // Lyrics button on the media card (Flags.islandLyrics); off also stops
    // fetching, so no track details go to lrclib.net.
    readonly property bool showLyrics: QsSingletons.Flags.islandLyrics !== false
    readonly property bool clipboardEnabled: true
    readonly property bool calendarEnabled: true
    readonly property real weatherLatitude: 0
    readonly property real weatherLongitude: 0
    readonly property bool privacyIndicators: true
    readonly property bool capsLockIndicator: true
    readonly property bool bluetoothAlerts: true
    readonly property bool timerSound: true
    readonly property string timerSoundFile: "/usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"
}
