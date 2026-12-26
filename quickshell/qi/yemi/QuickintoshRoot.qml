import qs.qi.startup as Startup
import qs.qi.file_drag
import "../island-shelf"
import qs.qi.services as RenderPolicy
import qs.qi.components
import qs.qi.settingsapp
import qs.qi.quicklook
import qs.qi.capture
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import ".."
import "../../singletons" as QsSingletons
import "../../modules/island" as FirstIsland
import Quickshell.Services.Notifications
import qs.qi.services
import qs.qi.ui.topbar.statusarea
import qs.qi.ui.topbar.statusarea.ai
import qs.qi.ui.topbar.statusarea.battery
import qs.qi.ui.topbar.statusarea.volume
import qs.qi.ui.topbar.statusarea.controlcenter.panels
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.ui.topbar
import qs.qi.ui.topbar.statusarea.controlcenter
import qs.qi.ui.topbar.menubar.applemenu
import qs.qi.ui.dock
import qs.qi.ui.topbar.statusarea.spotlight
import qs.qi.ui.osd
import qs.qi.ui.switcher
import qs.qi.workspaceoverview
import qs.qi.ui.lockscreen
import qs.qi.ui.desktop
import qs.qi.ui.widgets

// From Quickintosh (GPL-3.0-or-later), shell.qml @ assembled, built by qi/tools/qi-root.py; see qi/NOTICE.
// The Quickintosh bar style (Flags.barStyle "quickintosh"): their whole desktop, as they ship it.
Scope {
    id: appRoot
    // YEMI-Shell: the shell's notification server feeds theirs (no second server); the notch
    // bridge also hands each notification to the notch.
    NotchBridge { keys: false }
    // YEMI-Shell: the first island (modules/island, with the media card) when rosa is not chosen,
    // sitting in their menu bar.
    LazyLoader {
        active: QsSingletons.Flags.islandKindUsed !== "rosa"
        FirstIsland.FirstIsland { inMenuBar: true; ownLive: true }
    }
    // YEMI-Shell: island keys and `qs ipc call island open|close ...` drive rosa's island here too
    // (yemi/RosaBridge: Home, Stats, Calendar, Music...), as they do in the island bar style.
    LazyLoader {
        active: QsSingletons.Flags.islandKindUsed === "rosa"
        RosaBridge { integration: rosaIsland }
    }
    property bool bootReady:false
    property bool startupCovered:true
    onStartupCoveredChanged: if (!startupCovered) Startup.Gate.pending = false
    Timer {
        interval:160;repeat:true;triggeredOnStart:true
        running:appRoot.bootReady && appRoot.startupCovered
        onTriggered:if(!bootLayers.running)bootLayers.running=true
    }
    Process {
        id:bootLayers
        command:["hyprctl","-j","layers"]
        stdout:StdioCollector {onStreamFinished:if(!text.includes("quickintosh:startup"))appRoot.startupCovered=false}
        onExited:code=>{if(code!==0)appRoot.startupCovered=false}
    }
    readonly property bool dockReady: !ShellConfig.options.dockAppearance.enable ||
        (bootDock.active && !bootDock.loading && bootDock.item !== null)
    readonly property bool desktopReady: (GameMode.enabled && !KeepAwake.enabled) ||
        (bootDesktop.active && !bootDesktop.loading && bootDesktop.item !== null)
    readonly property int bootStage: {
        if (bootReady) return 5
        if (!ShellConfig.ready) return 0
        if (!startupDecided) return 1
        if (lockScreen.locked) return 4
        if (!interfaceShown) return 2
        return 2 + Number(dockReady) + Number(desktopReady)
    }
    // Recheck after component construction and pending startup bindings settle.
    function commitBoot() {
        if (!bootReady && bootStage === 4) {
            bootReady = true
            if (Quickshell.env("QUICKINTOSH_BOOT_QS")) bootNotify.running = true
        }
    }
    onBootStageChanged: if (bootStage === 4) Qt.callLater(commitBoot)
    Process {
        id: bootNotify
        command: ["timeout", "2", Quickshell.env("QUICKINTOSH_BOOT_QS") || "qs",
                  "-p", (Quickshell.shellDir + "/qi") + "/BootScreen.qml", "ipc", "call", "startup", "finish"]
    }

    property var windowManager:WindowManager
    property var macKeyboard: MacKeyboard
    // YEMI-Shell: no audio-share router (intelligence/share_audio.py reroutes the microphone)

    function publishMenuButtons(){StatusMenuState.openedPanels=({ccOpened:appRoot.ccOpened,wifiOpened:appRoot.wifiOpened,ethernetOpened:appRoot.ethernetOpened,bluetoothOpened:appRoot.bluetoothOpened,batteryOpened:appRoot.batteryOpened,volumeOpened:appRoot.volumeOpened})}
    Connections {target:appRoot
        function onCcOpenedChanged(){appRoot.publishMenuButtons()}
        function onWifiOpenedChanged(){appRoot.publishMenuButtons()}
        function onEthernetOpenedChanged(){appRoot.publishMenuButtons()}
        function onBluetoothOpenedChanged(){appRoot.publishMenuButtons()}
        function onBatteryOpenedChanged(){appRoot.publishMenuButtons()}
        function onVolumeOpenedChanged(){appRoot.publishMenuButtons()}
        Component.onCompleted:appRoot.publishMenuButtons()
    }

    property var topBarMenuOwners:({})
    function syncTopBarPanel(name) {
        let owner=topBarMenuOwners[name]
        if(!owner){owner={closeRequested:()=>{appRoot[name]=false}};topBarMenuOwners[name]=owner}
        if(appRoot[name])StatusMenuState.activate(owner)
        else StatusMenuState.release(owner)
    }
    Connections {
        target:appRoot
        function onCcOpenedChanged(){appRoot.syncTopBarPanel("ccOpened")}
        function onNotifCenterOpenedChanged(){appRoot.syncTopBarPanel("notifCenterOpened")}
        function onAppleMenuOpenedChanged(){appRoot.syncTopBarPanel("appleMenuOpened")}
        function onSpotlightOpenedChanged(){appRoot.syncTopBarPanel("spotlightOpened")}
        function onAiOpenedChanged(){appRoot.syncTopBarPanel("aiOpened")}
    }
    IntelligenceEdgeGlow{}
    EmojiPicker{}
    SelectionActions {}
    ActionRing {}
    DragBasket {}
    TransformWindow {}
    // YEMI-Shell: one media player (Quickintosh's floating player removed)
    FloatingTray {}
    property var renderPolicy:RenderingState
    readonly property var displayManager:MonitorState
    readonly property var notificationAudio:NotificationAudio
    LazyLoader{active:appRoot.interfaceShown;DesktopMenuLayer{}}
    FullscreenPrivacy{}
    Binding{target:AudioFeedback;property:"panelOpen";value:appRoot.volumeOpened || appRoot.ccOpened}
    Binding{target:AudioFeedback;property:"nativeVisible";value:_osd._visible}
    // YEMI-Shell: no SettingsRuntime (applies Hyprland input settings and its own auto-lock)
    WidgetSettings{}
    QuickLookIntegration {enabled:appRoot.interfaceShown;locked:lockScreen.locked}
    // YEMI-Shell: no WallpaperTheming (the shell's theme pipeline sets Hyprland and GTK colours)
    GlobalShortcut {appid:"quickintosh";name:"clipboard";description:I18n.tr("Open clipboard history");onPressed:{LauncherState.pendingAction="clipboard";LauncherState.requested()}}
    CaptureIntegration {
        enabled:appRoot.interfaceShown
        locked:lockScreen.locked
        onCaptured: {appRoot.spotlightOpened=false;appRoot.aiOpened=false;appRoot.ccOpened=false;appRoot.notifCenterOpened=false;appRoot.appleMenuOpened=false;appRoot.wifiOpened=false;appRoot.ethernetOpened=false;appRoot.bluetoothOpened=false;appRoot.batteryOpened=false;appRoot.volumeOpened=false;NotchState.close()}
    }
    Connections{
        target:MenuCoordinator
        function onOpening(){
            appRoot.ccOpened=false;appRoot.notifCenterOpened=false;appRoot.appleMenuOpened=false
            appRoot.wifiOpened=false;appRoot.ethernetOpened=false;appRoot.bluetoothOpened=false;appRoot.batteryOpened=false
            appRoot.volumeOpened=false;appRoot.spotlightOpened=false;appRoot.aiOpened=false;NotchState.close()
        }
    }
    onAnySubmenuOpenedChanged:if(appRoot.anySubmenuOpened)MenuCoordinator.close()
    ScreenEdges{enabled:appRoot.interfaceShown && !lockScreen.locked}
    QuickNote{id:quickNote}
    HotCorners{
        enabled:appRoot.interfaceShown && !lockScreen.locked
        onActionRequested:action=>{
            MenuCoordinator.close()
            if(lockScreen.locked)return
            if(action==="controlCenter")appRoot.ccOpened=true
            else if(action==="notifications")appRoot.notifCenterOpened=true
            else if(action==="launchpad")LauncherState.openApplications()
            else if(action==="spotlight"){LauncherState.pendingAction="spotlight";LauncherState.requested()}
            else if(action==="clipboard"){LauncherState.pendingAction="clipboard";LauncherState.requested()}
            else if(action==="widgets")WidgetState.galleryZone="desktop"
            else if(action==="quickNote")quickNote.open()
            else if(action==="focus")NotifService.dndEnabled=!NotifService.dndEnabled
            else if(action==="lock")lockScreen.lock()
            else if(action==="sleep")Quickshell.execDetached(["hyprctl","dispatch","dpms","off"])
        }
    }
    RosaIntegration {
        id: rosaIsland
        enabled: !appRoot.startupCovered && appRoot.interfaceShown && appRoot.riceBarVisible && ShellConfig.options.topbar.notchVisible
                 && QsSingletons.Flags.islandKindUsed === "rosa" /* YEMI-Shell: Flags.islandKind */
        locked: lockScreen.locked
        brightness: _osd.brtValue
        onSettingsOpening: { appRoot.ccOpened = false; appRoot.notifCenterOpened = false; appRoot.spotlightOpened = false; NotchState.close() }
    }

    GlobalShortcut {
        appid: "quickintosh"
        name: "spotlight"
        description: I18n.tr("Open Spotlight")
        onPressed: { LauncherState.pendingAction = "spotlight"; LauncherState.requested() }
    }
    GlobalShortcut {
        appid: "quickintosh"
        name: "launchpad"
        description: I18n.tr("Open Launchpad")
        onPressed: LauncherState.openApplications()
    }

    // Local Nix integration: no installer or compositor keybind replacement.
    PersistentProperties {
        id: riceReloadState
        reloadableId: "rice-shell-runtime"
        property bool barVisible: true
        property double requestedAt: 0
        property double completedAt: 0
        property string lastError: ""
    }
    property alias riceBarVisible: riceReloadState.barVisible
    Connections {
        target: Quickshell
        function onReloadCompleted() {
            riceReloadState.completedAt = Date.now()
            riceReloadState.lastError = ""
            Quickshell.inhibitReloadPopup()
        }
        function onReloadFailed(errorString) { riceReloadState.lastError = errorString }
    }
    function riceReload() {
        riceReloadState.requestedAt = Date.now()
        riceReloadState.lastError = ""
        FileDragState.reload()
    }
    GlobalShortcut {
        id: riceReloadShortcut
        appid: "quickintosh"
        name: "reload"
        description: I18n.tr("Reload Quickintosh")
        onPressed: Qt.callLater(appRoot.riceReload)
    }
    IpcHandler {
        target: "rice"
        function status(): string { return appRoot.bootReady ? "ready" : "loading" }
        function bootProgress(): int { return appRoot.bootStage }
        function reloadStatus(): string {
            return JSON.stringify({requestedAt: riceReloadState.requestedAt,
                completedAt: riceReloadState.completedAt, error: riceReloadState.lastError})
        }
        function reload(): void {
            // Coalesce queued requests and reply before replacing the graph.
            Qt.callLater(appRoot.riceReload)
        }
        function state(): string {
            return JSON.stringify({ launcher: appRoot.spotlightOpened,
                controlCenter: appRoot.ccOpened, notifications: appRoot.notifCenterOpened,
                session: appRoot.appleMenuOpened, bar: appRoot.riceBarVisible,
                dock: ShellConfig.options.dockAppearance.enable,
                theme: ShellConfig.options.appearance.mode, widgets: WidgetState.galleryZone,
                dnd: NotifService.dndEnabled, ai: appRoot.aiOpened,
                gameMode: GameMode.enabled, keepAwake: KeepAwake.enabled,
                nightlight: NightShift.enabled, locked: lockScreen.locked })
        }
        function prepareStop(): void { if (GameMode.enabled) GameMode.disable() }
        function clipboard(): void { LauncherState.pendingAction = "clipboard"; LauncherState.requested() }
        function emoji(): void { appRoot.spotlightOpened=false;appRoot.ccOpened=false;appRoot.notifCenterOpened=false;appRoot.appleMenuOpened=false;EmojiState.toggle() }
        function command(): void { LauncherState.pendingAction = "command"; LauncherState.requested() }
        function launchpad(): void { LauncherState.openApplications() }
        function spotlight(): void { LauncherState.pendingAction = "spotlight"; LauncherState.requested() }
        function launcher(): void { appRoot.spotlightOpened = !appRoot.spotlightOpened }
        function controlCenter(): void { appRoot.ccOpened = !appRoot.ccOpened }
        function notifications(): void { appRoot.notifCenterOpened = !appRoot.notifCenterOpened }
        function session(): void { appRoot.appleMenuOpened = !appRoot.appleMenuOpened }
        function bar(): void { appRoot.riceBarVisible = !appRoot.riceBarVisible }
        function dock(): void { ShellConfig.options.dockAppearance.enable = !ShellConfig.options.dockAppearance.enable }
        function quickNote(): void { quickNote.open() }
        function settings(): void { SettingsLauncher.open("") }
        function about(): void { appRoot.aboutOpened=true }
        function applyBackground(target:string,encoded:string):void {
            const path=decodeURIComponent(encoded)
            if(!path.startsWith("/") || !["wallpaper","lockscreen"].includes(target))return
            WallpaperSettings.apply("",target,{path:path,video:WallpaperSettings.isVideo(path)})
        }
        function wallpaper(): void { SettingsLauncher.open("WallpaperPage") }
        function theme(): void { ShellConfig.options.appearance.mode = Theme.isDark ? "light" : "dark" }
        function nightlight(): void { NightShift.toggle() }
        function widgetGallery(zone: string): void { WidgetState.galleryZone = ["desktop", "notifCenter"].includes(zone) ? zone : "" }
        function widgets(): void { WidgetState.galleryZone = WidgetState.galleryZone === "desktop" ? "" : "desktop" }
        function dnd(): void { NotifService.dndEnabled = !NotifService.dndEnabled }
        function ai(): void {if(AiConfig.provider==='chatgpt'){appRoot.openAccountAssistant('voice')}else appRoot.aiOpened=!appRoot.aiOpened}
        function gameMode(): void { GameMode.toggle() }
        function keepAwake(): void { KeepAwake.toggle() }
        function closePanels(): void {
            EmojiState.close()
            appRoot.spotlightOpened = false
            appRoot.ccOpened = false
            appRoot.notifCenterOpened = false
            appRoot.appleMenuOpened = false
            appRoot.aiOpened = false
            WidgetState.galleryZone = ""
        }
    }

    onCcOpenedChanged: { if (ccOpened) notifCenterOpened = false }
    onNotifCenterOpenedChanged: { if (notifCenterOpened) ccOpened = false }
    property bool ccOpened:          false
    property bool appleMenuOpened:   false
    property bool aboutOpened:       false
    property bool spotlightOpened:   false

    function openAccountAssistant(mode) {
        IntelligencePopupState.present(mode)
    }
    property bool aiOpened:          false
    property bool notifCenterOpened: false
    property bool wifiOpened:        false
    property bool ethernetOpened:        false
    property bool bluetoothOpened:   false
    property int  wifiX:             0
    property int  ethernetX:             0
    property int  bluetoothX:        0
    property bool batteryOpened:     false
    property int  batteryX:          0
    property bool volumeOpened:      false
    property int  volumeX:           0
    property bool interfaceShown:    false
    property bool startupDecided:    false

    Connections {
        target: WorkspaceWatcher

        function onChanged() {
            appRoot.ccOpened          = false
            appRoot.appleMenuOpened   = false
            appRoot.spotlightOpened   = false
            appRoot.aiOpened          = false
            appRoot.notifCenterOpened = false
            appRoot.wifiOpened        = false
            appRoot.ethernetOpened        = false
            appRoot.bluetoothOpened   = false
            appRoot.batteryOpened     = false
            appRoot.volumeOpened      = false
            NotchState.close()
        }
    }

    readonly property bool anySubmenuOpened: ccOpened || appleMenuOpened || aboutOpened ||
        spotlightOpened || aiOpened || notifCenterOpened || wifiOpened || ethernetOpened || bluetoothOpened ||
        batteryOpened || volumeOpened || NotchState.expanded

    Variants {
        model: appRoot.interfaceShown && appRoot.riceBarVisible ? Quickshell.screens : []
        PanelWindow {
    Binding on visible { when: Startup.Gate.pending; value: false }

            id: topBarWindow
            readonly property bool overviewVisible: missionControl.presented && screen?.name === WorkspaceOverviewState.output
            required property var modelData
            property bool _revealed: true
            readonly property int barHeight: 32
            screen: modelData
            anchors { top: true; left: true; right: true }
            implicitHeight: 420
            color: "transparent"
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: topBarWindow.hideBar ? 0 : barHeight
            Binding { target: WorkspaceOverviewState; property: "menuBarZone"; when: topBarWindow.screen?.name === WorkspaceOverviewState.output; value: topBarWindow.exclusiveZone }
            WlrLayershell.keyboardFocus: NotchState.expanded ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            mask: NotchState.visualState === "idle" ? _barMask : _fullMask

            Region {
                id: _barMask
                item: _topBarItem
                Region { item: _topBarTriggerZone }
            }

            Region {
                id: _fullMask
                item: _topBarItem
                Region { item: _topBarTriggerZone }
                Region { item: _topBarItem.notchExpandedPanel }
            }

            HyprlandFocusGrab {
                active: NotchState.expanded
                windows: [topBarWindow]
                onCleared: NotchState.close()
            }

            readonly property bool hideBar: MenuBarMetrics.hides(MenuBarMetrics.hideMode,
                PrivacyPresentation.fullscreen(topBarWindow.screen?.name || ""))
            onHideBarChanged: {
                if (hideBar && !appRoot.anySubmenuOpened && !_topBarLeaveDetector.hovered)
                    _topBarHideTimer.restart()
                else {
                    _topBarHideTimer.stop()
                    _revealed = true
                }
            }

            Connections {
                target: appRoot
                function onAnySubmenuOpenedChanged() {
                    if (!topBarWindow.hideBar) return
                    if (appRoot.anySubmenuOpened) {
                        _topBarHideTimer.stop()
                        topBarWindow._revealed = true
                    } else if (!_topBarLeaveDetector.hovered) {
                        _topBarHideTimer.restart()
                    }
                }
            }

            Component.onCompleted: {
                if (topBarWindow.hideBar && !appRoot.anySubmenuOpened) _topBarHideTimer.restart()
            }

            MouseArea {
                id: _topBarTriggerZone
                anchors { top: parent.top; left: parent.left; right: parent.right }
                height: 4
                hoverEnabled: true
                visible: topBarWindow.hideBar && !topBarWindow._revealed
                z: 10
                onEntered: {
                    _topBarHideTimer.stop()
                    topBarWindow._revealed = true
                }
            }

            Timer {
                id: _topBarHideTimer
                interval: 700
                onTriggered: {
                    if (topBarWindow.hideBar && !appRoot.anySubmenuOpened) topBarWindow._revealed = false
                }
            }

            MenuBarBackground {
                anchors.fill:_topBarItem
                overviewVisible: topBarWindow.overviewVisible
                fullscreen:PrivacyPresentation.fullscreen(topBarWindow.screen.name)
            }
            // YEMI-Shell: their notch is not used (Flags.islandKind: the first island or rosa)
            Binding { target: ShellConfig.options.topbar; property: "islandProvider"; value: "rosa" }
            TopBar {
                id: _topBarItem
                overviewVisible: topBarWindow.overviewVisible
                hostWindow:       topBarWindow
                notifServer:      null // YEMI-Shell: NotchBridge feeds the notch
                anchors.topMargin: (topBarWindow.hideBar && !topBarWindow._revealed) ? -topBarWindow.barHeight : 0
                Behavior on anchors.topMargin {
                    enabled: topBarWindow.hideBar
                    NumberAnimation { duration:RenderPolicy.ShellMotion.duration(220); easing.type: Easing.OutCubic }
                }

                HoverHandler {
                    id: _topBarLeaveDetector
                    enabled: topBarWindow.hideBar
                    onHoveredChanged: {
                        if (!topBarWindow.hideBar) return
                        if (hovered) {
                            _topBarHideTimer.stop()
                        } else if (!appRoot.anySubmenuOpened) {
                            _topBarHideTimer.restart()
                        }
                    }
                }
                appleMenuOpened:  appRoot.appleMenuOpened
                spotlightOpened:  appRoot.spotlightOpened
                notifUnreadCount: NotifService.unreadCount
                onToggleCC:           appRoot.ccOpened           = !appRoot.ccOpened
                onToggleAppleMenu:    appRoot.appleMenuOpened    = !appRoot.appleMenuOpened
                onToggleSpotlight:    appRoot.spotlightOpened    = !appRoot.spotlightOpened
                onToggleAI:{if(AiConfig.provider==='chatgpt'){appRoot.openAccountAssistant('text')}else appRoot.aiOpened=!appRoot.aiOpened}
                onToggleNotifCenter:  appRoot.notifCenterOpened  = !appRoot.notifCenterOpened
                onToggleWifi:         (x) => { appRoot.wifiX = x; appRoot.wifiOpened = !appRoot.wifiOpened }
                onToggleEthernet:         (x) => { appRoot.ethernetX = x; appRoot.ethernetOpened = !appRoot.ethernetOpened }
                onToggleBluetooth:    (x) => { appRoot.bluetoothX = x; appRoot.bluetoothOpened = !appRoot.bluetoothOpened }
                onToggleBattery:      (x) => { appRoot.batteryX = x; appRoot.batteryOpened = !appRoot.batteryOpened }
                onToggleVolume:       (x) => { appRoot.volumeX = x; appRoot.volumeOpened = !appRoot.volumeOpened }
            }
        }
    }

    AppleMenuWindow {
        opened: appRoot.appleMenuOpened
        onCloseRequested: appRoot.appleMenuOpened = false
        onOpenAbout:      appRoot.aboutOpened     = true
        onLockRequested:  lockScreen.lock()
        onPowerRequested: function(action) { PowerState.request(action) }
    }
    PowerConfirmWindow {
        action: PowerState.action
        onCancelled: PowerState.clear()
        onConfirmed: function(action) {
            PowerState.clear()
            var cmd = ""
            if (action === "poweroff")
                cmd = "hyprshutdown -t 'Extinction...' --post-cmd 'systemctl poweroff' || systemctl poweroff"
            else if (action === "reboot")
                cmd = "hyprshutdown -t 'Redémarrage...' --post-cmd 'systemctl reboot' || systemctl reboot"
            else if (action === "bios")
                cmd = "hyprshutdown -t 'Redémarrage vers le BIOS...' --post-cmd 'systemctl reboot --firmware-setup' || systemctl reboot --firmware-setup"
            else if (action === "logout")
                cmd = "hyprshutdown -t 'Déconnexion...' || hyprctl dispatch 'hl.dsp.exit()'"
            if (cmd.length > 0)
                Quickshell.execDetached(["sh", "-c", cmd])
        }
    }
    AboutWindow {
        opened: appRoot.aboutOpened
        onCloseRequested: appRoot.aboutOpened = false
    }
    ControlCenter {
        opened: appRoot.ccOpened
        onClosing: appRoot.ccOpened = false
    }
    ControlGallery {}
    LazyLoader { id: bootDesktop; activeAsync: appRoot.interfaceShown && (!GameMode.enabled || KeepAwake.enabled); DesktopLayer {} }
    WidgetGallery {}
    LazyLoader { id: bootDock; activeAsync: appRoot.interfaceShown && ShellConfig.options.dockAppearance.enable; Dock {} }
    WindowSwitcher {}
    WorkspaceOverview { id: missionControl }
    StageManager {}
    SpotlightWindow {
        opened: appRoot.spotlightOpened
        onCloseRequested: appRoot.spotlightOpened = false
    	onOpenRequested:  appRoot.spotlightOpened = true
    }
    AiWindow {
        opened: appRoot.aiOpened
        onClosing: appRoot.aiOpened = false
    }
    NotifCenter {
        opened:      appRoot.notifCenterOpened
        notifServer: null // YEMI-Shell
        onClosing:   appRoot.notifCenterOpened = false
    }
    // YEMI-Shell: the corner banners only when rosa's island is off; with it on, a notification arrives on
    // the island (qi/yemi/notchnotifpop, owner 2026-12-26)
    LazyLoader {
        active: !rosaIsland.enabled
        NotifPopup {
            notifServer: null // YEMI-Shell: reads NotifService
        }
    }

    OSD {
        id: _osd
        blocked: rosaIsland.osdActive || appRoot.ccOpened
                 || appRoot.wifiOpened || appRoot.ethernetOpened
                 || appRoot.bluetoothOpened
                 || appRoot.aiOpened
                 || appRoot.notifCenterOpened
                 || appRoot.spotlightOpened
        batteryShowing: _batteryOSD.isShowing
    }

    BatteryOSD {
        id: _batteryOSD
    }

    // YEMI-Shell: no NotificationServer here (the shell owns the one server)

    // YEMI-Shell: locking runs the owner's lock (hypr/scripts/lock.sh, qylock), not their session lock
    QtObject {
        id: lockScreen
        readonly property bool locked: false
        function lock() { Quickshell.execDetached(["sh", "-c", "exec \"$HOME/.config/hypr/scripts/lock.sh\""]) }
    }

    Process {
        id: startupLockCheck
        command: ["sh", "-c", "m=\"${XDG_RUNTIME_DIR:-/tmp}/quickintosh-startup-lock\"; if [ -e \"$m\" ]; then echo skip; else : > \"$m\"; echo lock; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "lock") lockScreen.lock()
                else appRoot.interfaceShown = true
            }
        }
    }

    function decideStartup() {
        if (startupDecided || !ShellConfig.ready) return
        startupDecided = true
        interfaceShown = true // YEMI-Shell: never lock at start-up
    }

    Connections {
        target: ShellConfig
        function onReadyChanged() { appRoot.decideStartup() }
    }

    Connections {
        target: lockScreen
        function onLockedChanged() {
            if (!lockScreen.locked && appRoot.startupDecided) appRoot.interfaceShown = true
        }
    }

    Timer {
        interval: 6000
        running: true
        onTriggered: {
            if (!appRoot.interfaceShown && !lockScreen.locked) appRoot.interfaceShown = true
        }
    }

    Component.onCompleted: { ShelfState.desktop=true; appRoot.decideStartup() }

    StatusSubMenuWindow {
        opened: appRoot.wifiOpened
        xPos: appRoot.wifiX
        onCloseRequested: appRoot.wifiOpened = false
        contentComponent: Component {
            CCWifiPanel { opened: appRoot.wifiOpened }
        }
    }

    StatusSubMenuWindow {
        opened: appRoot.ethernetOpened
        xPos: appRoot.ethernetX
        onCloseRequested: appRoot.ethernetOpened = false
        contentComponent: Component {
            EthernetPanel {}
        }
    }

    StatusSubMenuWindow {
        opened: appRoot.bluetoothOpened
        xPos: appRoot.bluetoothX
        onCloseRequested: appRoot.bluetoothOpened = false
        contentComponent: Component {
            CCBluetoothPanel { panelOpen: appRoot.bluetoothOpened }
        }
    }

    StatusSubMenuWindow {
        opened: appRoot.batteryOpened
        xPos: appRoot.batteryX
        onCloseRequested: appRoot.batteryOpened = false
        contentComponent: Component {
            BatteryPanel {}
        }
    }

    StatusSubMenuWindow {
        glassMaterial:true
        opened: appRoot.volumeOpened
        xPos: appRoot.volumeX
        onCloseRequested: appRoot.volumeOpened = false
        contentComponent: Component {
            VolumePanel {}
        }
    }
}
