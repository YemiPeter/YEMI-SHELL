pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/island/lib/style.js" as Style
import "flagsfile.js" as Shared

/**
 * Shared session flags persisted to a small JSON file and watched for
 * external change, so every Shell by Yemi daemon (pill, bar, sidebar)
 * reads and writes the same Do-Not-Disturb and Keep-Awake state live
 * without a second notification server or idle inhibitor. Toggling in
 * one surface updates the others on the next file event, and the state
 * survives a daemon restart.
 *
 * Merged from Shell by Yemi's Flags.qml – this is now the unified
 * project-wide Flags.
 */
Singleton {
    id: root

    /// Whether debug-level console logging is enabled
    readonly property bool debug: {
        const envDebug = Quickshell.env("QS_DEBUG")
        return envDebug === "1" || envDebug === "true"
    }

    /// Version of the flags.json layout this build writes. Bump it and append a
    /// function to `migrations` whenever a key is renamed, removed or changes
    /// meaning. Adding a brand-new key needs no migration: its default applies.
    readonly property int currentSchema: 1

    /// migrations[n] upgrades a file from schema n to n+1. Each receives the
    /// adapter and may read old keys and set new ones. Never edit a shipped
    /// migration; add a new one.
    readonly property var migrations: [
        // 0 -> 1: files written before versioning. Layout is unchanged, so
        // there is nothing to rewrite; stamping the version is the migration.
        function (a) {}
    ]

    property alias schemaVersion: adapter.schemaVersion
    property alias dnd: adapter.dnd
    property alias dndLevel: adapter.dndLevel
    property alias keepAwake: adapter.keepAwake
    property alias time12h: adapter.time12h
    property alias clockSeconds: adapter.clockSeconds
    property alias paletteMode: adapter.paletteMode
    property alias themeStyle: adapter.themeStyle
    property alias systemMood: adapter.systemMood
    property alias staticGrayscaleAccents: adapter.staticGrayscaleAccents
    property alias uiScale: adapter.uiScale
    property alias reduceMotion: adapter.reduceMotion
    property alias themeGtk: adapter.themeGtk
    property alias themeQt: adapter.themeQt
    property alias manualHue: adapter.manualHue
    property alias manualDark: adapter.manualDark
    property alias manualSat: adapter.manualSat
    property alias uiFont: adapter.uiFont
    property alias pillOpacity: adapter.pillOpacity
    property alias idleLockMin: adapter.idleLockMin
    property alias idleScreenOffMin: adapter.idleScreenOffMin
    property alias idleSuspendMin: adapter.idleSuspendMin
    property alias weatherCity: adapter.weatherCity
    property alias recordCountdown: adapter.recordCountdown
    property alias recordDir: adapter.recordDir
    property alias recordFps: adapter.recordFps
    property alias recordQuality: adapter.recordQuality
    property alias recordCursor: adapter.recordCursor
    property alias recordMic: adapter.recordMic
    property alias recordDesktop: adapter.recordDesktop
    property alias recordClearedBefore: adapter.recordClearedBefore
    property alias altSwitcherEnabled: adapter.altSwitcherEnabled
    property alias altSwitcherAdvanceOnTap: adapter.altSwitcherAdvanceOnTap
    property alias altSwitcherLayout: adapter.altSwitcherLayout
    property alias altSwitcherNoVisualUi: adapter.altSwitcherNoVisualUi
    property alias altSwitcherBackgroundOpacity: adapter.altSwitcherBackgroundOpacity
    property alias altSwitcherPanelAlignment: adapter.altSwitcherPanelAlignment
    property alias altSwitcherMonochromeIcons: adapter.altSwitcherMonochromeIcons
    // Smart audio safeguard (Master Audio card in the Panels index).
    property alias audioSafeguard: adapter.audioSafeguard
    property alias audioSafeMax: adapter.audioSafeMax
    property alias barLeftVisible: adapter.barLeftVisible
    property alias barRightVisible: adapter.barRightVisible
    property alias barAppIcons: adapter.barAppIcons
    property alias barAppIconTint: adapter.barAppIconTint
    property alias barAppName: adapter.barAppName
    property alias barShadow: adapter.barShadow
    property alias barStyle: adapter.barStyle
    property alias islandGlass: adapter.islandGlass
    property alias islandDockMode: adapter.islandDockMode
    property alias islandDockMagnify: adapter.islandDockMagnify
    property alias islandDockPinned: adapter.islandDockPinned
    property alias islandWidgets: adapter.islandWidgets
    property alias islandCalendarLook: adapter.islandCalendarLook
    property alias islandExtensions: adapter.islandExtensions
    property alias islandNotifLook: adapter.islandNotifLook
    property alias islandNotifPop: adapter.islandNotifPop
    property alias islandFavourites: adapter.islandFavourites
    property alias islandTrayLook: adapter.islandTrayLook
    property alias islandSoundLook: adapter.islandSoundLook
    property alias islandAiLook: adapter.islandAiLook
    property alias pomodoroFocus: adapter.pomodoroFocus
    property alias pomodoroBreak: adapter.pomodoroBreak
    property alias pomodoroLongBreak: adapter.pomodoroLongBreak
    property alias pomodoroRounds: adapter.pomodoroRounds
    property alias islandAiAgent: adapter.islandAiAgent
    property alias islandDisplayCard: adapter.islandDisplayCard
    property alias islandVolumeCard: adapter.islandVolumeCard
    property alias islandPowerCard: adapter.islandPowerCard
    property alias islandWifiCard: adapter.islandWifiCard
    property alias islandBluetoothCard: adapter.islandBluetoothCard
    property alias islandMaterial: adapter.islandMaterial
    property alias islandRestClock: adapter.islandRestClock
    property alias islandTime: adapter.islandTime
    property alias barClock: adapter.barClock
    property alias barClockFont: adapter.barClockFont
    property alias barBackground: adapter.barBackground
    property alias barControls: adapter.barControls
    property alias barBatteryPercent: adapter.barBatteryPercent
    property alias barControlsAnimated: adapter.barControlsAnimated
    property alias barControlsOff: adapter.barControlsOff
    property alias islandFaceScripts: adapter.islandFaceScripts
    // The date and time are on the island (true) or on the bar's right side (false), never both (modules/island/lib/style.js).
    readonly property bool islandShowsTime: Style.islandShowsTime(adapter.barStyle, adapter.islandTime, adapter.islandRestClock)
    property alias batteryLevels: adapter.batteryLevels
    property alias batteryOnPlug: adapter.batteryOnPlug
    property alias batteryOnUnplug: adapter.batteryOnUnplug
    property alias batteryOnFull: adapter.batteryOnFull
    property alias islandBot: adapter.islandBot
    property alias islandRestBattery: adapter.islandRestBattery
    property alias islandRestSmartBattery: adapter.islandRestSmartBattery
    property alias islandRestMusic: adapter.islandRestMusic
    property alias islandRestTimer: adapter.islandRestTimer
    property alias islandRestStopwatch: adapter.islandRestStopwatch
    property alias islandRestPomodoro: adapter.islandRestPomodoro
    property alias islandRestMeeting: adapter.islandRestMeeting
    property alias islandRestHot: adapter.islandRestHot
    property alias islandRestRecord: adapter.islandRestRecord
    property alias islandRestMicCam: adapter.islandRestMicCam
    property alias islandRestDnd: adapter.islandRestDnd
    property alias islandRestAwake: adapter.islandRestAwake
    property alias islandRestProgress: adapter.islandRestProgress
    property alias islandRestWaiting: adapter.islandRestWaiting
    property alias islandRestTimerUrgent: adapter.islandRestTimerUrgent
    property alias islandDisplayLook: adapter.islandDisplayLook
    property alias islandVolumeLook: adapter.islandVolumeLook
    property alias islandWifiLook: adapter.islandWifiLook
    property alias islandBluetoothLook: adapter.islandBluetoothLook
    property alias appFamily: adapter.appFamily
    property alias islandClipLook: adapter.islandClipLook
    property alias islandLiveLook: adapter.islandLiveLook
    property alias islandAwakeLook: adapter.islandAwakeLook
    property alias islandLyrics: adapter.islandLyrics
    property alias islandWeatherPlace: adapter.islandWeatherPlace
    property alias islandKind: adapter.islandKind
    // The island actually shown: the Original Island is parked, so this is "rosa" (modules/island/lib/style.js).
    readonly property string islandKindUsed: Style.islandKind(adapter.islandKind)
    property alias islandDashboard: adapter.islandDashboard
    property alias backdropEffects: adapter.backdropEffects
    property alias backdropDim: adapter.backdropDim
    property alias backdropVignette: adapter.backdropVignette
    property alias backdropEnable: adapter.backdropEnable
    property alias backdropVignetteEnable: adapter.backdropVignetteEnable
    property alias backdropVignetteRadius: adapter.backdropVignetteRadius
    property alias backdropBlurRadius: adapter.backdropBlurRadius
    property alias backdropSaturation: adapter.backdropSaturation
    property alias backdropContrast: adapter.backdropContrast
    property alias wallpaperUseMainWallpaper: adapter.wallpaperUseMainWallpaper
    property alias wallpaperHideWhenFullscreen: adapter.wallpaperHideWhenFullscreen
    property alias wallpaperMultiMonitorEnable: adapter.wallpaperMultiMonitorEnable
    property alias wallpapersDirectory: adapter.wallpapersDirectory
    property alias wallpaperEnableAnimation: adapter.wallpaperEnableAnimation
    property alias wallpaperEnableBlur: adapter.wallpaperEnableBlur
    property alias wallpaperEnableAnimatedBlur: adapter.wallpaperEnableAnimatedBlur
    property alias wallpaperBlurRadius: adapter.wallpaperBlurRadius
    property alias wallpaperAnimatedBlurStrength: adapter.wallpaperAnimatedBlurStrength
    property alias wallpaperDim: adapter.wallpaperDim
    property alias wallpaperDynamicDim: adapter.wallpaperDynamicDim
    property alias wallpaperVideoEngine: adapter.wallpaperVideoEngine
    property alias wallpaperVideoAutoPause: adapter.wallpaperVideoAutoPause
    property alias mediaCavaWave: adapter.mediaCavaWave
    property alias mediaCavaStyle: adapter.mediaCavaStyle

    // Runs after every successful load. Old files are copied to
    // flags.json.bak-v<N> first, then upgraded one version at a time.
    function migrate() {
        const from = adapter.schemaVersion;
        if (from === root.currentSchema)
            return;
        if (from > root.currentSchema) {
            // Written by a newer shell. Leave it alone rather than guess.
            console.warn("[Flags] flags.json is schema " + from + ", this shell understands " + root.currentSchema + ". Keeping it as is.");
            return;
        }
        root._migrateFrom = from;
        backupProc.command = ["cp", "-n", file.path, file.path + ".bak-v" + from];
        backupProc.running = true;
    }

    property int _migrateFrom: 0

    Process {
        id: backupProc
        onExited: function (code) {
            if (code !== 0)
                console.warn("[Flags] could not back up flags.json (cp exit " + code + "); migrating anyway");
            for (let v = root._migrateFrom; v < root.currentSchema; v++) {
                try {
                    root.migrations[v](adapter);
                } catch (e) {
                    console.warn("[Flags] migration " + v + " -> " + (v + 1) + " failed: " + e);
                    return;
                }
            }
            adapter.schemaVersion = root.currentSchema;
        }
    }

    // True once flags.json has been read (or found missing). Until then every
    // setting reads its default, so start-up choices that must match the
    // saved value (the bar style) wait for this.
    property bool loaded: false

    // The file is read whole once, at the start (`file`). From then on `disk` reads and writes it as text and the settings are
    // taken over one by one (flagsfile.js): Quickshell's own writing puts the written values back when it is done, which undid
    // whatever had changed in the meantime, and dropped the settings this version does not know.
    property var known: ({})            // the file as it was last read or written
    property bool taking: false         // settings coming in from the file: nothing to write
    function mine() {
        const out = {};
        for (const k in adapter)
            if (k !== "objectName" && typeof adapter[k] !== "function") out[k] = adapter[k];
        return out;
    }
    function take(text) {
        const now = Shared.parse(text);
        if (!now)
            return;
        const news = Shared.news(now, known, mine());
        taking = true;
        for (const k in news)
            adapter[k] = news[k];
        taking = false;
        known = now;
    }
    Timer {
        id: save
        interval: 0                     // everything that changes in one go is one write
        onTriggered: {
            root.known = Shared.whole(root.known, root.mine());
            disk.setText(Shared.text(root.known));
        }
    }
    FileView {
        id: disk
        path: file.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: root.take(text())
        onSaveFailed: function(error) { console.warn("[Flags] could not write flags.json: " + error); }
    }

    FileView {
        id: file
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/quickshell/flags.json"
        blockLoading: true
        printErrors: false

        onAdapterUpdated: if (!root.taking) save.restart()
        onLoaded: { root.known = Shared.parse(text()) || {}; root.migrate(); root.loaded = true; }
        onLoadFailed: function(error) {
            root.loaded = true;
            if (error === FileViewError.FileNotFound) {
                // Fresh install: nothing to migrate, start at the current layout.
                adapter.schemaVersion = root.currentSchema;
                save.restart();
            }
        }

        JsonAdapter {
            id: adapter
            // 0 means "file has no schemaVersion", i.e. it predates versioning.
            property int schemaVersion: 0
            property bool dnd: false
            property string dndLevel: "dnd"
            property bool keepAwake: false
            property bool time12h: false
            property bool clockSeconds: false
    property string paletteMode: "dynamic"
    property string themeStyle: "yemi"
    property string systemMood: "dark"
            property bool staticGrayscaleAccents: false
            property real uiScale: 1.0
            property bool reduceMotion: false
            property bool themeGtk: true
            property bool themeQt: true
            property int manualHue: 30
            property bool manualDark: true
            property real manualSat: 0.5
            property string uiFont: ""
            property real pillOpacity: 0.55
            property int recordCountdown: 5
            property string recordDir: ""
            property int recordFps: 60
            property string recordQuality: "high"
            property bool recordCursor: true
            property bool recordMic: true
            property bool recordDesktop: true
            property int idleLockMin: 5
            property int idleScreenOffMin: 6
            property int idleSuspendMin: 0
            property string weatherCity: ""
            property real recordClearedBefore: 0
            property bool altSwitcherEnabled: true
            // Advance-on-tap: each Alt+Tab tap moves the highlight AND focuses
            // that window immediately (iNiR's next() does this unconditionally;
            // here it is a user toggle, default off).
            property bool altSwitcherAdvanceOnTap: false
            // Layout preset for the switcher overlay: "grid" (default tile
            // grid), "list" (vertical rows) or "compact" (icon-only strip).
            property string altSwitcherLayout: "grid"
            // Cycle-only mode (iNiR's "No visual UI"): Alt+Tab never draws the
            // overlay — each tap focuses the next window directly. Implies
            // advance-on-tap, since there is no UI left to confirm with.
            property bool altSwitcherNoVisualUi: false
            // Card frost strength: fill opacity of the switcher card. Applies
            // only while the general Look blur is on (Hyprland); with blur off
            // the card goes solid so text stays readable.
            property real altSwitcherBackgroundOpacity: 0.72
            // Horizontal placement of the switcher card (list layout only).
            property string altSwitcherPanelAlignment: "center"
            // Tint the app icons to the card's foreground colour so the switcher
            // reads as one flat mono surface (iNiR's "Tint app icons").
            property bool altSwitcherMonochromeIcons: false
            // ── Smart audio safeguard (Master Audio card) ──────────────────────
            // Master switch for the whole volume-safeguard system. ON: every
            // writer (keybinds, OSD, mixer fader, bar popup, this card) clamps
            // to audioSafeMax and the jump-guard/ramp stay armed. OFF: the cap
            // lifts to the hard ceiling (hardMaxValue, 200%) and nothing is
            // stepped — the plain, unguarded behaviour.
            property bool audioSafeguard: true
            // The loudest the sink may go while the safeguard is on. 1.0 = 100%
            // (unity); above that is deliberate boost territory.
            property real audioSafeMax: 1.0
            // Side-pill visibility (bar left = workspaces, right = network /
            // volume / battery). The pill remains the always-available surface;
            // these let users collapse the bar to a single-pill layout.
            property bool barLeftVisible: true
            property bool barRightVisible: true
            property bool barAppIcons: true
            property bool barAppIconTint: false
            property bool barAppName: true         // the Mac style: the app in use shows its name
            // Floating drop shadow behind the bar strip, center pill, and app
            // icons so they read as lifted off the wallpaper. Niri-only: the
            // toggle is hidden on Hyprland (see Compositor.qmlShadows).
            property bool barShadow: true
            // Which bar style the shell loads: "pill" (default) or "island"
            // (floating dynamic island, modules/island). Read through
            // modules/island/lib/style.js normalizeBarStyle().
            property string barStyle: "pill"
            // Island style: see-through fill frosted by Hyprland's layer blur.
            property bool islandGlass: true
            // Island style dock (docs/ISLAND.md item 6): "autohide" (default)
            // or "always" (windows keep clear of it); the hover wave; the
            // pinned apps' ids in dock order.
            property string islandDockMode: "autohide"
            property bool islandDockMagnify: true
            property var islandDockPinned: []
            // the island widget strip's cards, in order (services/WidgetStrip.qml); null = the default set
            property var islandWidgets: null
            // the Calendar card's month look: clean / busy / weeks / agenda (notchhome.js CAL_LOOKS)
            property string islandCalendarLook: "clean"
            property var islandExtensions: null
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
            // the Mac style's bar (docs/BAR.md): the pill behind its button, the controls button itself, the number in its
            // battery, the panel with moving buttons or the simple one, and the panel's buttons that are switched off
            property bool barBackground: true
            property bool barControls: true
            property bool barBatteryPercent: true
            property bool barControlsAnimated: true
            property var barControlsOff: []
            // the island's face: the scripts that were changed, { event: { steps: [[expression, seconds]], loop } }
            property var islandFaceScripts: ({})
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
            // Which island the island and Mac styles show: "island" (the first island, with the
            // media card) or "rosa" (rosa's island). The old value "notch" means "island".
            property string islandKind: "island"
            // Rosa's island opens into the NotchBar-style dashboard (docs/ISLAND-DASHBOARD.md, built step
            // by step) instead of rosa's own Home.
            property bool islandDashboard: true
    property bool backdropEffects: true
    property real backdropDim: 0.20
    property real backdropVignette: 0.35
    property bool backdropEnable: true
    property bool backdropVignetteEnable: true
    property real backdropVignetteRadius: 0.7
    property real backdropBlurRadius: 0
    property real backdropSaturation: 0
    property real backdropContrast: 0
    property bool backdropEnableAnimatedBlur: false
    property bool wallpaperUseMainWallpaper: true
    property bool wallpaperHideWhenFullscreen: false
    property bool wallpaperMultiMonitorEnable: false
    property string wallpapersDirectory: ""
                                    property bool wallpaperEnableAnimation: false
            property bool wallpaperEnableBlur: false
            property bool wallpaperEnableAnimatedBlur: false
            property int wallpaperBlurRadius: 32
            property int wallpaperAnimatedBlurStrength: 70
            property real wallpaperDim: 0
            property real wallpaperDynamicDim: 0
            // ── Animated wallpaper engine (mpvpaper) ────────────────────────────
            // Video (mp4/webm/mkv/avi/mov) and GIF wallpapers are routed through
            // mpvpaper: mpv hardware-decodes in its own process on a layer-shell
            // background surface, fully outside quickshell's render loop. This is
            // dramatically cheaper than QML AnimatedImage (CPU decodes every GIF
            // frame at full size inside the shell process). OFF falls back to the
            // QML paths (crossfader for images, AnimatedImage for GIFs).
            property bool wallpaperVideoEngine: true
            // Pass mpvpaper's auto-pause: mpv pauses (≈0% CPU) whenever the
            // wallpaper surface is hidden (fullscreen apps over it, screen off).
            property bool wallpaperVideoAutoPause: true
            // Audio visualizer on the media surfaces (pill card + music panel).
            // mediaCavaStyle picks the iNiR VisualizerPlayer preset's renderer:
            // "wave" (filled waveform, the iNiR default) or "bars" (mirrored VU
            // meter).
            property bool mediaCavaWave: true
            property string mediaCavaStyle: "wave"
        }
    }
}