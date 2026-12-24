// @ pragma Env QS_NO_RELOAD_POPUP=1
// @ pragma Env QSG_RENDER_LOOP=threaded
// @ pragma Env QT_QUICK_FLICKABLE_WHEEL_DECELERATION=10000

import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import qs.compositor
import QtQuick 6.10
import "services" as QsServices
import "singletons" as QsSingletons
import "modules/pill" as Pill
// Quickintosh layer (qi/): Quickshell only registers a qs.* folder as a module when
// this root file imports it; the island style is loaded later by a Loader and cannot
// register new ones. Private names, never used here. Every qs.qi module used
// anywhere must be listed (tests/test_qi_safety.py checks).
import qs.qi.capture as QiModule0
import qs.qi.components as QiModule1
import qs.qi.components.glass as QiModule2
import qs.qi.file_drag as QiModule3
import qs.qi.quicklook as QiModule4
import qs.qi.rosa.overlays as QiModule5
import qs.qi.rosa.panels as QiModule6
import qs.qi.rosa.reusables as QiModule7
import qs.qi.rosa.services as QiModule8
import qs.qi.services as QiModule9
import qs.qi.settingsapp as QiModule10
import qs.qi.startup as QiModule11
import qs.qi.tahoedock as QiModule12
import qs.qi.ui.desktop as QiModule13
import qs.qi.ui.dock as QiModule14
import qs.qi.ui.lockscreen as QiModule15
import qs.qi.ui.osd as QiModule16
import qs.qi.ui.settings.pages as QiModule17
import qs.qi.ui.settings.widgets as QiModule18
import qs.qi.ui.switcher as QiModule19
import qs.qi.ui.topbar as QiModule20
import qs.qi.ui.topbar.menubar as QiModule21
import qs.qi.ui.topbar.menubar.activewindows as QiModule22
import qs.qi.ui.topbar.menubar.applemenu as QiModule23
import qs.qi.ui.topbar.menubar.globalmenu as QiModule24
import qs.qi.ui.topbar.menubar.globalmenu.data as QiModule25
import qs.qi.ui.topbar.notch as QiModule26
import qs.qi.ui.topbar.notch.activities as QiModule27
import qs.qi.ui.topbar.notch.dashboard as QiModule28
import qs.qi.ui.topbar.statusarea as QiModule29
import qs.qi.ui.topbar.statusarea.ai as QiModule30
import qs.qi.ui.topbar.statusarea.battery as QiModule31
import qs.qi.ui.topbar.statusarea.bluetooth as QiModule32
import qs.qi.ui.topbar.statusarea.clock as QiModule33
import qs.qi.ui.topbar.statusarea.controlcenter as QiModule34
import qs.qi.ui.topbar.statusarea.controlcenter.panels as QiModule35
import qs.qi.ui.topbar.statusarea.notifcenter as QiModule36
import qs.qi.ui.topbar.statusarea.spotlight as QiModule37
import qs.qi.ui.topbar.statusarea.systemtray as QiModule38
import qs.qi.ui.topbar.statusarea.volume as QiModule39
import qs.qi.ui.topbar.statusarea.wifi as QiModule40
import qs.qi.ui.widgets as QiModule41
import qs.qi.ui.widgets.types as QiModule42
import qs.qi.workspaceoverview as QiModule43
import qs.qi.yemi as QiModule44
import "modules/pill/Singletons"
import "modules/background" as Background
import "modules/island/lib/style.js" as Style

ShellRoot {
    id: root

    // Reference to the bar window (set when BarWrapper loads)
    property var barWindow: null

    // Compositor integration
    readonly property var compositor: Compositor

    // Initialize services immediately
    readonly property var audio: QsServices.Audio
    readonly property var brightness: QsServices.Brightness
    readonly property var conflictKiller: QsServices.ConflictKiller
    readonly property var firstRun: QsServices.FirstRunExperience
    // Calendar reminders (island Calendar card, C3) run from start, dashboard open or not.
    readonly property var reminders: QsServices.Reminders
    // Stats card history (CPU, memory, network a minute, 24 hours kept) records from start.
    readonly property var statsHistory: QsServices.StatsHistory
    // Songs played lately (the music card's idle face), remembered from start.
    readonly property var recentMusic: QsServices.RecentMusic
    // The island's battery warnings (20, 10, 5 %) watch from start.
    readonly property var powerAlerts: QsServices.PowerAlerts
    // The island's Bluetooth strip: which device came or went.
    readonly property var btEvents: QsServices.BtEvents
    // The island's Wi-Fi strip: network events and the internet check.
    readonly property var netEvents: QsServices.NetEvents

    // Every `qs ipc call` entry point lives in Ipc.qml.
    Ipc {
        shell: root
        altSwitcher: altSwitcherLoader
    }

    // Bar style (Flags.barStyle): "pill" loads the bar and the pill; "island"
    // loads only the island (strict mode: nothing of the pill runs). Pill
    // screen keys are routed to the island in Ipc.qml.
    // "" until flags.json is read, so neither style is built from the default
    // value and then torn down (a pill flash at start-up in island style).
    readonly property string barStyle: QsSingletons.Flags.loaded ? Style.normalizeBarStyle(QsSingletons.Flags.barStyle) : ""

    Loader {
        id: barLoader
        active: root.barStyle === "pill"
        source: "modules/bar/BarWrapper.qml"
        onLoaded: root.barWindow = item
        onActiveChanged: if (!active) root.barWindow = null
    }

    Loader {
        id: islandLoader
        active: root.barStyle === "island"
        source: "modules/island/IslandRoot.qml"
    }

    // "quickintosh": Quickintosh's whole desktop (menu bar, control centre, dock,
    // Spotlight, widgets...), built from their shell.qml by qi/tools/qi-root.py.
    LazyLoader {
        id: quickintoshLoader
        active: root.barStyle === "quickintosh"
        source: "qi/yemi/QuickintoshRoot.qml"
    }


    // Pill overlay windows (one per screen). Pill style only: in the island
    // style the pill is fully off (docs/ISLAND.md item 3, strict mode).
    Variants {
        model: root.barStyle === "pill" ? Quickshell.screens : []
        Pill.PillOverlay {
            modelData: modelData
            barWindow: root.barWindow
        }
    }

    // Background renderer windows (one per screen) — single layer now.
    // Backdrop.qml is the sole background component (Wallpaper.qml was
    // collapsed into it during the wallpaper rearchitect). Niri-only: on
    // Hyprland awww/skwd owns the wallpaper and no QML backdrop is needed.
    Variants {
        model: Compositor.isNiri ? Quickshell.screens : []
        Background.Backdrop {
            modelData: modelData
        }
    }


    // Music Panel
    Loader {
        id: musicPanelLoader
        source: "modules/music/MusicPanel.qml"
    }

    // Alt+Tab window overview (see modules/altswitcher/AltSwitcher.qml).
    // Driven by the `altSwitcher` IpcHandler in Ipc.qml; compositor binds call
    // next/previous (niri: Alt+Tab in config.d/70-binds.kdl, Hyprland:
    // ALT+Tab in hypr modules/binds.lua). Instantiated on niri and Hyprland
    // so both compositors get the overview; all `altSwitcher` IPC callers
    // null-check altSwitcherLoader.item.
    Loader {
        id: altSwitcherLoader
        active: Compositor.isNiri || Compositor.isHyprland
        source: "modules/altswitcher/AltSwitcher.qml"
    }

    // === Path Properties ===
    property string homePath: Quickshell.env("HOME")
    property string riceHome: Quickshell.env("RICE_HOME") || homePath + "/.config"
    property string configPath: riceHome + "/quickshell"
    property string wallpaperPath: Quickshell.env("RICE_WALLPAPERS") || (homePath + "/Pictures/Wallpapers")
    property string statePath: configPath + "/state"

    // === Music Panel State Properties ===
    property bool musicVisible: false
    property int savedGifIndex: 0
    property real savedMusicX: 100
    property real savedMusicY: 50
    function toggleMusic() { musicVisible = !musicVisible }

    Process {
        id: initStateDir
        command: ["bash", "-c",
            "mkdir -p '" + root.configPath + "/state' '" + root.wallpaperPath + "'"
        ]
        onExited: {
            if (!loadSavedGifIndexProc.running) loadSavedGifIndexProc.running = true
            if (!loadSavedMusicPosProc.running) loadSavedMusicPosProc.running = true
        }
    }

    Process {
        id: loadSavedGifIndexProc
        command: ["bash", "-c", "cat '" + root.statePath + "/gif-index' 2>/dev/null || echo '0'"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                var idx = parseInt(data.trim())
                root.savedGifIndex = isNaN(idx) ? 0 : idx
            }
        }
    }

    Process {
        id: loadSavedMusicPosProc
        command: ["bash", "-c", "cat '" + root.statePath + "/music-pos' 2>/dev/null || echo '100,50'"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                var parts = data.trim().split(",")
                var x = parseFloat(parts[0])
                var y = parseFloat(parts[1])
                root.savedMusicX = isNaN(x) ? 100 : x
                root.savedMusicY = isNaN(y) ? 50 : y
            }
        }
    }

    Process {
        id: saveStateProc
        property string stateKey: ""
        property string stateValue: ""
        command: ["bash", "-c", "mkdir -p '" + root.statePath + "' && echo '" + stateValue + "' > '" + root.statePath + "/" + stateKey + "'"]
    }

    function saveMusicPos(x, y) {
        saveStateProc.stateKey = "music-pos"
        saveStateProc.stateValue = Math.round(x) + "," + Math.round(y)
        saveStateProc.running = true
    }

    function saveState(key, value) {
        saveStateProc.stateKey = key
        saveStateProc.stateValue = value
        saveStateProc.running = true
    }

    Component.onCompleted: {
        if (QsSingletons.Flags.debug) console.log("QuickShell loaded successfully!")
        // Force-instantiate the Walls singleton at boot so its startup restore
        // (Niri syncSkwd / Hyprland hyprStartupRestore) runs immediately instead
        // of waiting for the wallpaper/background pill to be opened.
        try { var _walls = Walls } catch (e) { console.log("[shell.qml] Walls instantiate ERROR:", e) }
        initStateDir.running = true
    }
}
