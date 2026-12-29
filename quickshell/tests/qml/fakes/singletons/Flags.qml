pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/Flags.qml: only the keys the island reads.
Singleton {
    property real uiScale: 1
    property bool dnd: false
    property string dndLevel: "dnd"
    property string barStyle: "island"
    property bool islandGlass: true
    property bool islandDashboard: false
    property string islandDockMode: "autohide"
    property bool islandDockMagnify: true
    property var islandDockPinned: []
    property string islandCalendarLook: "clean"
    property var islandExtensions: null
    property string islandKind: "island"
    property string islandKindUsed: islandKind === "rosa" ? "rosa" : "island"   // tests still reach the parked Original Island
    property string islandNotifLook: "apps"
    property string islandNotifPop: "drop"
    property var islandFavourites: []
    property string islandTrayLook: "big"
    property string islandSoundLook: "devices"
    property string islandAiLook: "sessions"
    property int pomodoroFocus: 25
    property int pomodoroBreak: 5
    property int pomodoroLongBreak: 15
    property int pomodoroRounds: 4
    property string islandAiAgent: ""
    property bool islandDisplayCard: true
    property bool islandVolumeCard: true
    property bool islandPowerCard: true
    property bool islandWifiCard: true
    property bool islandBluetoothCard: true
    property string islandMaterial: "dynamic"
    property string islandRestClock: "twotone"
    property bool islandTime: false
    property var batteryLevels: [50, 20, 10, 5]
    property bool batteryOnPlug: true
    property bool batteryOnUnplug: true
    property bool batteryOnFull: true
    property bool islandBot: true
    property string barClock: "twotone"
    property string barClockFont: "grotesk"
    property bool barBackground: true
    property bool barControls: true
    property bool barBatteryPercent: true
    property bool barAppIcons: true
    property bool barAppName: true
    property bool barControlsAnimated: true
    property var barControlsOff: []
    property var islandFaceScripts: ({})
    readonly property bool islandShowsTime: barStyle !== "mac" || (islandTime && islandRestClock !== "off")
    property bool islandRestBattery: false
    property bool islandRestSmartBattery: false
    property string islandRestMusic: "clock"
    property string islandRestTimer: "ring"
    property string islandRestStopwatch: "ring"
    property string islandRestPomodoro: "ring"
    property string islandRestMeeting: "ring"
    property string islandRestHot: "chip"
    property string islandRestRecord: "stop"
    property string islandRestMicCam: "who"
    property string islandRestDnd: "sky"
    property string islandRestAwake: "cup"
    property string islandRestProgress: "bits"
    property string islandRestWaiting: "apps"
    property bool islandRestTimerUrgent: true
    property string islandDisplayLook: "horizon"
    property string islandVolumeLook: "wave"
    property string islandWifiLook: "radar"
    property string islandBluetoothLook: "device"
    property string appFamily: "auto"
    property string islandClipLook: "board"
    property string islandLiveLook: "list"
    property string islandAwakeLook: "ruler"
    property bool islandLyrics: true
    property string islandWeatherPlace: ""
}
