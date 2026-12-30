// From Quickintosh (GPL-3.0-or-later), rosa/overlays/IslandWindow.qml @ assembled; see qi/NOTICE.
import qs.qi.startup as Startup
import qs.qi.services as RenderPolicy
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes as Vec
import "../design"
import "../reusables"
import qs.qi.rosa.services
import "../../island-shelf" as ShelfVisual
import qs.qi.services as NativeSettings
import qs.services as QsSvc
import "../../../singletons" as QsSingletons
import "../../yemi/notchrest" as NotchRest
import "../../yemi/notchrest/notchrest.js" as NotchRestJs
import Quickshell.Services.UPower as RestUP
import "../../yemi/bar/bar.js" as BarSize // YEMI-Shell: the bar's size
import "../../yemi/notchsize/size.js" as NotchSize // YEMI-Shell: the exact size
import "../../yemi/notchflip" as NotchFlip
import "../../yemi/notchtune" as NotchTune
import "../../yemi/notchdesk" as NotchDesk
import "../../yemi/notchlining" as NotchLining
import "../../yemi/notchlining/lining.js" as LiningJs
import "../../yemi/notchlevel" as NotchLevel
import "../../yemi/notchlevel/level.js" as LevelJs

PanelWindow {
    Binding on visible { when: Startup.Gate.pending; value: false }

    WlrLayershell.namespace: "qs-island"
    WlrLayershell.layer: WlrLayer.Overlay
    id: win
    readonly property bool inOverview: NativeSettings.WorkspaceOverviewState.opened
        && win.modelData.name === NativeSettings.WorkspaceOverviewState.output
    property real overviewOpacity: inOverview ? 0 : 1
    Behavior on overviewOpacity {
        NumberAnimation {
            duration: NativeSettings.ShellMotion.duration(win.inOverview ? 150 : 220)
            easing.type: Easing.OutCubic
        }
    }
    Binding { target: win.contentItem; property: "opacity"; value: win.overviewOpacity }
    property double notificationDismissAt: 0
    property bool notificationWheelUsed: false
    function dismissCompactNotification() {
        const now = Date.now()
        if (win.wide || win.hub.kind !== 'notif' || now - notificationDismissAt < 350) return
        notificationDismissAt = now
        win.hub.doneNotif()
    }

    required property var modelData
    required property var hub
    screen: modelData

    readonly property bool mine:
        IslandConfig.s("where") === "all"
        || (Focus.screen && Focus.screen.name === modelData.name)

    readonly property bool blocked: NativeSettings.PrivacyPresentation.fullscreen(win.modelData.name) && !(IslandConfig.besideBar && win.hub.kind === "low") // YEMI-Shell: a low battery shows over a full-screen app

    readonly property bool presentationWanted:win.mine && win.wanted && IslandConfig.s("enabled") && !win.blocked && !IslandBus.locked
    property real presentationProgress:presentationWanted ? 1:0
    onPresentationWantedChanged:{
        if(!presentationWanted){NativeSettings.ShelfState.editing=false;win.dashboardRequested=false;win.forced=false;win.hub.voicePeek=false}
        else {fold.land();birth.land()}
    }
    Behavior on presentationProgress {NumberAnimation {duration:NativeSettings.SettingsPreferences.accessibility.reduceMotion ? 0:hiddenEventReveal.active ? 240:560;easing.type:Easing.InOutCubic}}
    function phase(start,end){const p=Math.min(idleVisibility.progress,presentationProgress);const k=Math.max(0,Math.min(1,(p-start)/(end-start)));return k*k*(3-2*k)}
    readonly property bool entering:presentationWanted && !idleVisibility.hideRequested
    readonly property real corePhase:entering ? phase(0,.56):phase(0,.6)
    readonly property real leftPhase:entering ? phase(.48,.76):phase(.78,1)
    readonly property real rightPhase:entering ? phase(.64,.9):phase(.88,1)
    readonly property real privacyPhase:entering ? phase(.82,1):phase(.60,.82)
    readonly property bool idleEligible:
        !desk.wanted /* YEMI-Shell: notch desk */ && !gauge.up /* YEMI-Shell: level */ && !win.dashboardRequested && !win.dashboardCover && (win.hub.kind === "clock" || win.hub.kind === "")
        && !win.hub.miniMedia && win.hub.leftKind === ""
        && !win.hub.pinned && !win.hub.demoWide && !win.seeking
        && !comet.on && !suck.on
        && !win.pointerIn && !win.hovering && !win.wide
        && !(IslandConfig.s("privacy") && Privacy.active && !(NativeSettings.PrivacyPreferences.hideFullscreen && Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen))
    readonly property bool suppressIdleClock:
        IslandConfig.s("idleAutoHide") && IslandConfig.s("idleHideSeconds") === 0
        && win.idleEligible
    IdleVisibility {
        id:idleVisibility
        autoHide:IslandConfig.s("idleAutoHide")
        idle:win.idleEligible && !hiddenEventReveal.active && !IslandBus.locked
        delayMs:IslandConfig.s("idleHideSeconds")*1000
        animate:!NativeSettings.SettingsPreferences.accessibility.reduceMotion
    }
    Connections{
        target:IslandBus
        function onLockedChanged(){
            win.pointerIn=false;win.hovering=false;win.forced=false
            if(!IslandBus.locked){idleVisibility.reset();birth.land()}
        }
    }
    readonly property bool wanted: win.dashboardRequested || win.dashboardCover || IslandConfig.s("reserveClockSpace") ||
        win.hub.kind !== "" || win.hub.miniMedia || win.hub.leftKind !== ""
        || win.seeking || comet.on || suck.on

    readonly property bool seeking:
        IslandBus.searching && IslandBus.searchScreen === win.modelData.name

    visible: win.presentationProgress>0.001 && win.overviewOpacity > 0 && !IslandBus.locked && IslandConfig.s("enabled") && !idleVisibility.fullyHidden
             && ((win.mine && !win.blocked && win.wanted)
                 || birth.value > 0.01 || (win.presentationProgress>0.001))

    QtObject{Component.onCompleted:win.syncPrivacyHandoff();Component.onDestruction:NativeSettings.PrivacyPresentation.setCorner(win.modelData.name,false)}
    readonly property bool sideActivitiesVisible:!hiddenEventReveal.active && win.mine && win.wanted && !win.blocked
        && !idleVisibility.hideRequested && !IslandBus.locked && IslandConfig.s("enabled")
    onSideActivitiesVisibleChanged:Qt.callLater(function(){goo.requestSync()})
    readonly property bool privacyHandoff:win.mine && !IslandBus.locked &&
        (!IslandConfig.s("enabled") || win.blocked || !win.wanted || idleVisibility.hideRequested)
    function syncPrivacyHandoff(){NativeSettings.PrivacyPresentation.setCorner(win.modelData.name,win.privacyCornerRequested)}
    readonly property bool privacyCornerRequested:win.privacyHandoff && IslandConfig.s("privacy") && Privacy.active
    onPrivacyCornerRequestedChanged:syncPrivacyHandoff()
    readonly property bool attachedNotch:(win.modelData.name===Quickshell.screens[0]?.name ? IslandConfig.s("surfaceMode"):IslandConfig.s("externalSurfaceMode"))==="notch"
    readonly property bool inBar: IslandConfig.s("inBar")
    readonly property bool atTop:
        win.inBar ? Prefs.barAtTop : IslandConfig.s("edge") === "top"

    anchors {
        top: win.atTop
        bottom: !win.atTop
        left: true
        right: true
    }

    implicitHeight: Math.min(win.modelData.height, Math.max(320,
        IslandConfig.s("mediaBigHeight") + IslandConfig.s("offsetY") + 80,
        IslandConfig.s("wideHeight") + IslandConfig.s("offsetY") + 80))

    exclusiveZone: -1
    color: "transparent"
    function toggleDashboardFromPointer(){
        if(!win.presentationWanted || !IslandConfig.s("dashboardEnabled"))return;
        pointerLeave.stop();
        if(win.hoverOpened){win.hoverOpened=false;return} // YEMI-Shell: a click keeps a hover-opened island open
        win.dashboardRequested=!win.dashboardRequested;
    }
    property bool dashboardPointerInside: false
    property bool dashboardRequested: false
    // YEMI-Shell: open on hover (IslandConfig shelfOpenOnHover; Settings → Dynamic Island → Opens on)
    property bool hoverOpened: false
    readonly property bool hoverOpenOn: IslandConfig.s("shelfOpenOnHover") === true
    function hoverMayOpen() { return win.hoverOpenOn && win.pointerIn && !win.dashboardRequested && win.presentationWanted
                              && IslandConfig.s("dashboardEnabled") && !win.seeking && !win.opened && (win.wideKind === "" || win.wideKind === "media") }
    Timer { id: hoverOpenTimer; interval: IslandConfig.s("shelfHoverDelay"); onTriggered: if (win.hoverMayOpen()) { win.dashboardRequested = true; win.hoverOpened = true } }
    Timer { id: hoverCloseTimer; interval: IslandConfig.s("shelfCollapseDelay")
            onTriggered: if (win.hoverOpened && !win.pointerIn && !win.dashboardPointerInside && !NativeSettings.ShelfState.holdOpen) { win.hoverOpened = false; win.dashboardRequested = false } }
    Connections { target: win   // its own listener: the window already has handlers of these names
        function onPointerInChanged() { if (win.pointerIn) { hoverCloseTimer.stop(); if (win.hoverOpenOn) hoverOpenTimer.restart() } else { hoverOpenTimer.stop(); if (win.hoverOpened) hoverCloseTimer.restart() } }
        function onDashboardPointerInsideChanged() { if (win.dashboardPointerInside) hoverCloseTimer.stop(); else if (win.hoverOpened && !win.pointerIn) hoverCloseTimer.restart() }
        function onDashboardRequestedChanged() { if (!win.dashboardRequested) win.hoverOpened = false } }
    // YEMI-Shell: tell the shelf whether the dashboard is open (yemi/RosaBridge toggles it)
    Connections { target: win; function onDashboardRequestedChanged() { if (win.lead) NativeSettings.ShelfState.yemiDashboardOpen = win.dashboardRequested } }
    property bool dashboardCover:false
    function openHomeFromLow(){if(hub.kind==="low")QsSvc.PowerAlerts.hideAwhile();hub.dismiss();collapseActivity();dashboardRequested=true;NativeSettings.ShelfState.reveal(0)}
    function collapseActivity(){force.stop();windupHold.stop();win.forced=false;win.hub.mediaBig=false;win.hub.voicePeek=false;win.hub.pinned=false;win.hushed=true;win.opened=false}
    onDashboardRequestedChanged:{
        if(dashboardRequested && !IslandConfig.s("dashboardEnabled")){dashboardRequested=false;return}
        if(dashboardRequested){collapseActivity();}
        else if(!win.visible)dashboardCover=false
    }


    Connections {
        target: win
        function onVisibleChanged() { if (!win.visible) win.dashboardRequested = false }
    }
    LazyLoader {
        id: yemiDashboardLoader
        active: IslandConfig.s("dashboardEnabled") && !IslandBus.locked
        IslandDashboard {
            output: win.modelData
            onSurfacePresented:if(win.dashboardRequested)win.dashboardCover=true
            hub:win.hub
            visible:win.visible && (win.dashboardRequested || win.dashboardCover)
            capsuleTop: stage.y + surface.y
            capsuleWidth: surface.width
            capsuleHeight: surface.height
            capsuleCorner: surface.corner // YEMI-Shell: size
            expanded: win.dashboardRequested
            onPointerChanged: inside => {
                win.dashboardPointerInside = inside;
                if (inside) pointerLeave.stop(); else pointerLeave.restart();
            }
            Component.onDestruction: win.dashboardPointerInside = false
            onDismissed: win.dashboardRequested = false
            onCollapseFinished:Qt.callLater(function(){if(!win.dashboardRequested)win.dashboardCover=false})
        }
    }

    // YEMI-Shell: tap outside closes the open dashboard. The grab holds the island and the dashboard,
    // so taps on either keep working; a tap anywhere else clears it. Starts once the dashboard is on screen.
    HyprlandFocusGrab {
        active: win.dashboardRequested && win.dashboardCover && !!yemiDashboardLoader.item
        windows: [win, yemiDashboardLoader.item].filter(w => !!w)
        onCleared: win.dashboardRequested = false
    }

    mask: Region { item: stage }

    // If the first frame was delayed, wide may already be true when
    // the presentation crosses its threshold. No second wideChanged follows.
    readonly property bool canFinishOpening:win.wide && win.visible && win.presentationWanted
        && hiddenEventReveal.allowExpansion && idleVisibility.progress>=.985 && win.presentationProgress>=.985
    onCanFinishOpeningChanged:if(canFinishOpening && !opened && !windupHold.running)opened=true
    // A dropped collapse notification must not leave an invisible input surface.
    Timer {
        interval:Math.max(450,IslandConfig.s("shelfAnimationMs")+250)
        running:win.dashboardCover && !win.dashboardRequested
        onTriggered:if(!win.dashboardRequested)win.dashboardCover=false
    }
    function expandCompactActivity(){
        if(!presentationWanted || seeking || dashboardRequested)return
        pointerLeave.stop()
        if(dashboardCover)dashboardCover=false
        // YEMI-Shell: meeting tap: the meeting flash joins the meeting
        if(hub.kind==="meeting" && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return}
        if(hub.kind==="tray"){NativeSettings.ShelfState.reveal(6);return}
        if(win.flipKind!==""){openHomeFromLow();return} // YEMI-Shell: low battery tap; the charger too
        if(win.restMeeting && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return} // YEMI-Shell: the meeting face joins
        if(win.restWaiting && IslandConfig.s("dashboardEnabled")){dashboardRequested=true;NativeSettings.ShelfState.reveal(4);return} // YEMI-Shell: the waiting face opens the Notifications page
        // YEMI-Shell: two at once: a press opens Home, or what finished a moment ago
        const goes=hub.tapGoes()
        if(goes!=="" && IslandConfig.s("dashboardEnabled")){
            dashboardRequested=true
            if(goes==="home"){NativeSettings.ShelfState.yemiViewRequest="";NativeSettings.ShelfState.reveal(0);NativeSettings.ShelfState.yemiViewRequest="home"}
            else {NativeSettings.ShelfState.reveal(8);NativeSettings.ShelfState.yemiToolRequest=goes}
            return
        }
        // YEMI-Shell: tap opens the dashboard, also while music plays
        if(wideKind==="" || wideKind==="media"){toggleDashboardFromPointer();return}
        force.stop()
        hushed=false
        forced=true
        if(canFinishOpening && !windupHold.running)opened=true
        bump()
    }
    property bool pointerIn: false
    property bool hovering: false

    Timer {
        id: pointerLeave
        interval: IslandConfig.s("shelfCollapseDelay")
        onTriggered: {
            if (win.dashboardRequested || win.pointerIn || win.dashboardPointerInside || NativeSettings.ShelfState.holdOpen) return;
            win.dashboardRequested=false;win.collapseActivity();
        }
    }

    Connections{target:IslandConfig;function onStyleChanged(){if(!IslandConfig.s("dashboardEnabled")){win.dashboardRequested=false;win.dashboardCover=false}}}
    Connections{target:NativeSettings.ShelfState;function onHoldOpenChanged(){if(!NativeSettings.ShelfState.holdOpen && win.dashboardRequested)pointerLeave.restart()}
    function onCloseRequested(){NativeSettings.ShelfState.editing=false;win.dashboardRequested=false}
    function onReveal(page){if(win.presentationWanted){win.dashboardRequested=true}}}
    DropArea{ x:stage.x; y:stage.y; width:stage.width;height:stage.height;keys:['text/uri-list'];onEntered:{pointerLeave.stop();win.dashboardRequested=true;NativeSettings.ShelfState.reveal(6)}
    onDropped:drop=>{NativeSettings.ShelfState.add(drop.urls);drop.acceptProposedAction()}}
    property bool forced: false
    property string previousKind: ""
    property real wheelAt: 0

    Timer {
        id: force
        interval: IslandConfig.s("autoWideMs")
        onTriggered: win.forced = false
    }

    readonly property bool bigEvent:
        win.hub.kind === "notif" || win.hub.kind === "alarm"
        || win.hub.kind === "remind"
        || win.hub.kind === "peri" // YEMI-Shell: bt: the Bluetooth strip stays small
        // YEMI-Shell: net: the Wi-Fi strip stays small
        || (win.hub.kind === "clip" && win.hub.clipImage !== "")
        || win.hub.kind === "shot"
        || (win.hub.kind === "cmd" && win.hub.cmd.big)
        || win.hub.kind === "weather"
        || win.hub.kind === "route" // YEMI-Shell: events: route
        || win.hub.kind === "away" // YEMI-Shell: events: away
        || win.hub.kind === "updates" // YEMI-Shell: events: updates
        || win.ringing
        || win.jarvis

    Connections {
        target: win.hub
        function onKindChanged() {
            if(["shot","notif","clip","cmd","weather","bt","peri","power","net","vpn","done","fail","desk","keys"].includes(win.previousKind) && win.hub.kind !== win.previousKind) {force.stop();win.forced=false;win.hushed=true;}
            win.previousKind=win.hub.kind;
            if (win.hub.kind === "")
                return;
            if (win.hub.kind !== "notif") win.bump();
            if (!IslandConfig.s("autoWide") || !win.bigEvent)
                return;
            win.forced = true;
            force.restart();
        }
    }

    readonly property bool big: win.hub.mediaBig && win.lead

    readonly property string wideKind: {
        if(!["clock","voice","media","sys","shot","gta","jarvis","osd",""].includes(win.hub.kind))return win.hub.kind;
        if (win.big)
            return "media";
        if (win.hub.demoWide)
            return win.hub.kind;
        if (win.bigEvent || win.hub.kind === "gta")
            return win.hub.kind;
        if (win.hub.kind === "voice") return "voice";
        if (win.hub.kind === "timer" || win.hub.kind === "record"
            || win.hub.kind === "net" || win.hub.kind === "vpn"
            || win.hub.kind === "print"
            || win.hub.kind === "cmd" || win.hub.kind === "shot")
            return win.hub.kind;
        if (Media.has)
            return "media";
        return "";
    }

    readonly property bool replying:
        win.hub.replyOn !== "" && win.hub.replyOn === win.modelData.name
        && win.wideKind === "notif"

    WlrLayershell.keyboardFocus: win.replying || win.asking ? WlrKeyboardFocus.Exclusive
                                                         : WlrKeyboardFocus.None

    property bool grabbing: false
    onBigChanged: {
        if (win.big)
            grabLater.restart();
        else {
            grabLater.stop();
            win.grabbing = false;
        }
    }
    Timer { id: grabLater; interval: 160; onTriggered: win.grabbing = win.big }

    readonly property bool bigMotion: win.big || bigSettle.running
        || wideSpan.value > IslandConfig.s("wideWidth") + 6
    Timer { id: bigSettle; interval: 1100 }
    Connections {
        target: win
        function onBigChanged() { bigSettle.restart(); }
    }

    HyprlandFocusGrab {
        active: win.grabbing
        windows: [win]
        onCleared: win.hub.mediaBig = false
    }

    Item {
        focus: win.big
        Keys.onEscapePressed: win.hub.mediaBig = false
        Keys.onSpacePressed: Media.toggle()
        Keys.onLeftPressed: Media.seekTo(Media.progress - 0.02)
        Keys.onRightPressed: Media.seekTo(Media.progress + 0.02)
    }

    readonly property bool notifTools: {
        if (win.wideKind !== "notif" || !win.hub.notifLive)
            return false;
        if (win.replying)
            return true;
        if (!win.hovering)
            return false;
        const n = win.hub.notifLive;
        if (n.hasInlineReply)
            return true;
        const a = n.actions;
        for (let i = 0; a && i < a.length; i++) {
            if (a[i].text && a[i].identifier !== "default"
                && a[i].identifier !== "inline-reply")
                return true;
        }
        return false;
    }

    readonly property bool ringing:
        win.hub.kind === "call" && win.hub.callState === "ring"

    readonly property bool jarvis: win.hub.kind === "jarvis" && win.lead
    readonly property bool asking: win.jarvis && Jarvis.state === "askpass"

    readonly property bool wide:
        !(VoiceCalls.incoming && !VoiceCalls.showIncoming) && win.flipKind === "" &&
        win.wideKind !== "" && !win.seeking && !win.dashboardCover
        && ((win.hub.kind === "shot" || (win.hub.flashKind !== "" && win.bigEvent && IslandConfig.s("autoWide"))) || win.hub.pinned || win.forced || win.hub.demoWide || win.hub.voicePeek || VoiceCalls.showIncoming || win.replying
            || win.big
            || win.ringing
            || win.jarvis
            || false)

    onVisibleChanged: IslandBus.setExpanded(win.modelData.name,win.visible && win.wide)
    // YEMI-Shell: level held: held open, the bar at the screen's edge shows the volume and the brightness, and a strip on its way out is dropped
    readonly property bool levelBusy: win.wide || win.dashboardRequested || win.dashboardCover
    onLevelBusyChanged: { QsSvc.VolumeOrigin.islandOpen(win.modelData.name, win.levelBusy); if (win.levelBusy && win.hub.flashKind === "osd") win.hub.dismiss() }
    QtObject { Component.onDestruction: QsSvc.VolumeOrigin.islandOpen(win.modelData.name, false) }
    property bool opened: false
    HiddenEventReveal {
        id:hiddenEventReveal
        requested:win.wide
        hidden:idleVisibility.hideRequested || !win.visible
        visibilityProgress:Math.min(idleVisibility.progress,win.presentationProgress)
        collapseProgress:morph.value
        reducedMotion:NativeSettings.SettingsPreferences.accessibility.reduceMotion
        permitted:!IslandBus.locked && IslandConfig.s("enabled") && !win.blocked
        onFinished:restoreHidden=>{if(restoreHidden && idleVisibility.autoHide)idleVisibility.expired=true}
    }
    Connections{target:hiddenEventReveal;function onAllowExpansionChanged(){
        if(hiddenEventReveal.allowExpansion && win.wide){windupHold.stop();windup.target=0;win.opened=true}
    }}

    MorphSpring {
        id: windup
        springBack: true
        response: 0.22
        damping: 0.42
        epsilon: 0.002
        target: 0
    }

    Timer {
        id: windupHold
        interval: Motion.isleWindupMs
        Component.onCompleted: win.opened = win.wide
        onTriggered: {
            windup.target = 0;
            win.opened = win.wide && hiddenEventReveal.allowExpansion;
        }
    }

    Connections {
        target: win
        function onWideChanged() {
            if (win.wide) {
                if(!hiddenEventReveal.allowExpansion || idleVisibility.progress<.985 || win.presentationProgress<.985){win.opened=false;return}
                if (false /* YEMI-Shell: still */ && win.hub.kind !== "osd" && win.hub.kind !== "notif" /* YEMI-Shell: notif morph */ && !win.big && win.visible && birth.value > 0.9) {
                    windup.target = 1;
                    windupHold.restart();
                } else {
                    win.opened = true;
                }
            } else {
                windupHold.stop();
                windup.target = 0;
                win.opened = false;
            }
        }
    }

    property bool hushed: false
    onHoveringChanged: {
        if (!win.hovering)
            win.hushed = false;
        win.hub.gtaHover = win.hovering;
        win.hub.hold(win.modelData.name, win.hovering);
    }

    readonly property color mediaTint:
        IslandConfig.s("artTint") && artTint.found ? artTint.color
                                                   : Colors.accent

    readonly property bool droppyCompact:(pill.newEvent || (IslandConfig.s("interactionPreset")==="droppy" && !win.wide)) && !win.seeking

    // YEMI-Shell: pop-ups grey
    // YEMI-Shell: size: the closed island
    // YEMI-Shell: shape: 1 the notch, 0 the capsule; it moves only when somebody changes it while the island is there to be seen
    property real shape: win.attachedNotch ? 1 : 0
    readonly property bool reshaping: win.shape > 0 && win.shape < 1
    readonly property real hang: NotchSize.hang(win.shape)
    Behavior on shape {
        enabled: win.visible && win.presentationProgress > 0.98 && birth.value > 0.98 && NativeSettings.ShellMotion.motionScale > 0
        NumberAnimation { duration: NotchSize.MORPH }
    }
    readonly property var closedSize: NotchSize.between(win.shape, "small", win.modelData.height)
    // YEMI-Shell: flip: what flips in on the closed island ("" nothing), and the size it grows to
    readonly property string flipKind: win.hub.kind === "power" || win.hub.kind === "low" ? win.hub.kind : ""
    readonly property var middleSize: NotchSize.between(win.shape, "mid", win.modelData.height)
    readonly property bool liftPop: win.powerQuiet || win.hub.kind === "osd" || win.hub.kind === "notif" || pill.newEvent
    // YEMI-Shell: notch tune (in place of YEMI-Shell: music glow and YEMI-Shell: music tall)
    // YEMI-Shell: miccam tall
    readonly property bool restMicCam: pill.micCamShown && !win.wide && !win.liftPop
    // YEMI-Shell: dnd tall
    readonly property bool restDnd: pill.dndShown && !win.wide && !win.liftPop
    // YEMI-Shell: awake tall
    readonly property bool restAwake: pill.awakeShown && !win.wide && !win.liftPop
    // YEMI-Shell: progress tall
    readonly property bool restProgress: pill.progressShown && !win.wide && !win.liftPop
    // YEMI-Shell: waiting tall
    readonly property bool restWaiting: pill.waitingShown && !win.wide && !win.liftPop
    // YEMI-Shell: two at once: something else has the resting island, so music goes to the circle. Read from the sources, not
    // from the pill's faces: those wait for the music to leave
    readonly property bool besideMusic: NotchRestJs.besideMusic({
        meeting: win.hub.meetingUp,
        pomodoro: QsSingletons.Flags.islandRestPomodoro !== "off" && QsSvc.TimerService.pomodoroRunning,
        micCam: NativeSettings.MicCam.shown && IslandConfig.s("privacy"),
        progress: NativeSettings.Progress.shown,
        hot: QsSvc.Heat.hot })
    // YEMI-Shell: record tall
    readonly property bool restRecord: win.hub.kind === "record" && QsSingletons.Flags.islandRestRecord !== "off" && !win.wide && !win.liftPop
    // YEMI-Shell: heat tall
    readonly property bool restHot: QsSvc.Heat.hot && (win.hub.kind === "" || win.hub.kind === "clock") && !win.hub.miniMedia && !win.wide && !win.liftPop
    // (in place of YEMI-Shell: charge tall and YEMI-Shell: low tall)
    // YEMI-Shell: meeting tall
    readonly property bool restMeeting: QsSingletons.Flags.islandRestMeeting !== "off" && QsSvc.Reminders.meeting !== null
        && (win.hub.kind === "" || win.hub.kind === "clock" || win.hub.kind === "media") && !win.wide && !win.liftPop
    // YEMI-Shell: pomodoro tall
    readonly property bool restPomo: QsSingletons.Flags.islandRestPomodoro !== "off" && QsSvc.TimerService.pomodoroRunning
        && (win.hub.kind === "" || win.hub.kind === "clock" || win.hub.kind === "media") && !win.wide && !win.liftPop
    // YEMI-Shell: timer tall: the resting island grows while a timer runs (and the old sand stays off)
    // YEMI-Shell: stopwatch follows its own setting
    readonly property bool restTimer: (Timers.soonest && Timers.soonest.id === "stopwatch" ? QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer) !== "off" && win.hub.kind === "timer" && !win.wide && !win.liftPop
    property color bodyColor: QsSingletons.IslandTint.pop // YEMI-Shell: island material (resting and pop-ups)
    Behavior on bodyColor { ColorAnimation { duration: 220 } }

    readonly property color tint: {
        if (win.seeking)
            return IslandBus.hueOn ? IslandBus.hue : Colors.accent;
        if (!IslandConfig.s("tintEdge"))
            return Colors.outline;
        if (win.wide && win.wideKind === "media")
            return win.mediaTint;
        switch (win.hub.kind) {
        case "alarm":  return Colors.bad;
        case "remind": return Colors.warn;
        case "record": return Colors.bad;
        case "notif":  return iconTint.found ? iconTint.color : win.hub.notifTint;
        case "jarvis": return Jarvis.state === "askpass" ? Colors.warn
                            : Jarvis.state === "speaking" ? Qt.rgba(0.42, 0.74, 1.0, 1)
                            : Colors.accentAlt;
        case "call":   return win.hub.callState === "live" ? Colors.good
                            : callTint.found ? callTint.color : Colors.accent;
        case "osd":    return Feedback.channel === "source" ? Colors.accentAlt
                            : Feedback.channel === "light" ? Qt.rgba(1.0, 0.80, 0.42, 1)
                            : Colors.accent;
        case "timer":  return Colors.accentAlt;
        case "gta":    return "#f976b0";
        case "desk":   return Colors.accentAlt;
        case "peri":   return Peripherals.critical ? Colors.bad
                                                   : Colors.warn;
        case "power":
        case "low":    return Colors.outline; // YEMI-Shell: power neutral
        case "bt":     return Colors.outline;
        case "vpn":
        case "net":    return Colors.outline;
        case "print":  return Colors.accentAlt;
        case "focus":  return Dnd.active ? Qt.rgba(0.37, 0.36, 0.90, 1)
                                         : Colors.fgDim;
        case "route":  return Colors.accent;
        case "caps":   return Colors.warn;
        case "keys":   return Keyboard.code === "RU" ? Colors.accentAlt : Colors.accent;
        case "fail":   return Colors.bad;
        case "cmd":    return win.hub.cmd.ok ? Colors.good : Colors.bad;
        case "shot":   return Colors.fg;
        case "weather": return win.hub.skyInfo.kind === "snow" ? Qt.rgba(0.75, 0.85, 1, 1)
                                                               : Colors.accentAlt;
        case "done":   return Colors.good;
        case "download": return Colors.good;
        case "wall":   return win.hub.wallTone;
        case "clip":   return win.hub.flashGlyph === "󰌾" ? Colors.warn
                                                       : Colors.accentAlt;
        case "media":  return win.mediaTint;
        default:       return win.hub.miniMedia ? win.mediaTint
                                             : Colors.accent;
        }
    }

    readonly property bool lead:
        win.mine && (!Focus.screen || Focus.screen.name === win.modelData.name)
    readonly property bool loud: IslandConfig.s("sfx") && win.lead && win.visible

    property bool sounded: false
    onWideChanged: {
        IslandBus.setExpanded(win.modelData.name,win.visible && win.wide)
        if (!win.loud) {
            win.sounded = false;
            return;
        }
        if (win.wide) {
            if (win.wideKind === "notif" || win.wideKind === "shot") {
                win.sounded = false;
                return;
            }
            Sfx.isleOpen(win.hub.tone(win.hub.kind), !win.forced && !win.hub.demoWide);
            win.sounded = true;
        } else if (win.sounded) {
            Sfx.isleClose();
            win.sounded = false;
        }
    }

    Connections {
        target: win.hub
        function onFlashed(kind) {
            if (kind === "notif" && IslandConfig.s("autoWide") && win.bigEvent) {
                win.forced = true;
                force.restart();
            }
            if (!win.loud)
                return;
            if (kind === "done" || (kind === "cmd" && win.hub.cmd.ok && !win.hub.cmd.big))
                Sfx.isleOk();
            else if (kind === "fail" || (kind === "cmd" && !win.hub.cmd.ok && !win.hub.cmd.big))
                Sfx.isleFail();
        }
        function onSnapped() {
            if (win.loud)
                Sfx.isleShutter();
        }
    }

    MorphSpring {
        id: morph
        target: win.opened ? 1 : 0
        response: hiddenEventReveal.active ? 0.28:win.hub.kind === "osd" ? 0.18 : win.bigMotion ? 0.32 : Motion.isleOpenResponse
        damping: 1 // YEMI-Shell: still
        closeMs: win.bigMotion ? 240 : Motion.isleCloseMs
        softClose: win.bigMotion
    }

    MorphSpring {
        id: pillWidth
        enabled: !win.reshaping && NativeSettings.ShellMotion.motionScale > 0 // the shape has its own clock; no movement: at once
        springBack: true
        response: win.hub.kind === "osd" ? 0.34 /* YEMI-Shell: osd smooth */ : pillWidth.target > pillWidth.value
            ? 0.30 : Motion.isleWidthResponse
        damping: 1 // YEMI-Shell: still
        target: NotchSize.width(win.closedSize, !hiddenEventReveal.blank && pill.message && win.flipKind === "" && win.hub.flashKind !== "osd", pill.implicitWidth + (pill.newEvent || win.hub.kind === "voice" ? 0 : 26)) // YEMI-Shell: size
        epsilon: 0.25
        Component.onCompleted: pillWidth.land()
    }

    MorphSpring {
        id: birth
        target: win.mine && win.wanted && !(win.blocked && fold.value > 0.96) ? 1 : 0
    }

    MorphSpring {
        id: fold
        enabled: false
        response: 0.5
        damping: 1.0
        closeMs: 520
        softClose: true
        target: 0
    }

    MorphSpring {
        id: wideTall
        springBack: true
        response: win.bigMotion ? 0.32 : Motion.isleWidthResponse
        damping: 1 // YEMI-Shell: still
        epsilon: 0.25
        target: pill.newEvent ? Math.max(64, body.want + 24) /* YEMI-Shell: events */ :win.big ? IslandConfig.s("mediaBigHeight")
              : win.wideKind === "osd" ? 58
              : win.wideKind === "voice" ? Math.max(88, body.want + 20)
              : win.wideKind === "shot" ? Math.max(100, body.want + 24)
              : win.wideKind === "media" ? IslandConfig.s("mediaHeight")
              : win.wideKind === "jarvis" ? Math.max(IslandConfig.s("wideHeight"), body.want)
              : win.wideKind === "notif"
              ? (body.want > 0 ? body.want : body.guessH) + 24 /* YEMI-Shell: notif pop */
              : IslandConfig.s("wideHeight") + (win.notifTools ? 40 : 0)
        Component.onCompleted: wideTall.land()
    }

    MorphSpring {
        id: wideSpan
        springBack: true
        response: win.bigMotion ? 0.32 : 0.28
        damping: 1 // YEMI-Shell: still
        epsilon: 0.25
        target: pill.newEvent ? (body.wantW > 0 ? body.wantW : 320):win.wideKind === "notif" ? (body.wantW > 0 ? body.wantW : body.guessW) + 24 /* YEMI-Shell: notif pop */ : win.wideKind === "osd" ? 240 /* YEMI-Shell: osd strip size */ : win.wideKind === "shot" ? Math.max(500, IslandConfig.s("wideWidth")) : win.wideKind === "voice" ? IslandConfig.s("voiceCardWidth") : win.big ? IslandConfig.s("mediaBigWidth") : IslandConfig.s("wideWidth")
        Component.onCompleted: wideSpan.land()
    }

    MorphSpring {
        id: seek
        response: 0.40
        damping: 0.96
        closeMs: 260
        softClose: true
        target: win.seeking ? 1 : 0
    }

    FrameAnimation {
        running: ((win.seeking || seek.running)
                  && IslandBus.searchScreen === win.modelData.name)
                 || (IslandBus.watch > 0 && win.lead && !win.seeking)
        onTriggered: {
            const r = surface.mapToItem(comet, 0, 0);
            const q = surface.mapToItem(comet, surface.width, surface.height);
            IslandBus.isleX = r.x;
            IslandBus.isleY = r.y;
            IslandBus.isleW = q.x - r.x;
            IslandBus.isleH = q.y - r.y;
            IslandBus.isleScreen = win.modelData.name;
        }
    }

    property real beat: 0

    Connections {
        target: Cava
        enabled: (IslandConfig.s("glow") || IslandConfig.s("pulse"))
                 && (win.hub.miniMedia || win.big) && win.visible
        function onSmoothChanged() {
            const l = Cava.smooth;
            win.beat = Math.min(1, ((l[0] || 0) + (l[1] || 0)
                                    + (l[2] || 0)) / 2.4);
        }
    }

    Connections {
        target: win.hub
        function onMiniMediaChanged() {
            if (!win.hub.miniMedia)
                win.beat = 0;
        }
    }

    MorphSpring {
        id: dotLife
        response:.38;damping:0.9
        target: win.sideActivitiesVisible && stage.minimalOn ? 1 : 0
    }

    MorphSpring {
        id: slotLife
        response:.38;damping:0.9
        target: win.sideActivitiesVisible && stage.leftOn ? 1 : 0
    }

    readonly property real rimValue: {
        if (!IslandConfig.s("rim"))
            return -1;
        if (win.wide && win.wideKind === "media")
            return Media.hasPosition ? Media.progress : -1;
        switch (win.hub.kind) {
        case "peri":
            return win.hub.flashFraction;
        case "timer": // YEMI-Shell: no rim under the timer face
            return (Timers.soonest && Timers.soonest.id === "stopwatch" ? QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer) !== "off" ? -1 : Timers.soonest ? Timers.progress(Timers.soonest) : -1;
        case "media":
            return Media.hasPosition ? Media.progress : -1;
        }
        return -1;
    }

    readonly property bool rimBusy:
        IslandConfig.s("rim") && !IslandConfig.s("leftSlot")
        && IslandConfig.on("print") && Printing.jobs.length > 0

    MorphSpring {
        id: hoverLift
        springBack: true
        response: Motion.isleHoverResponse
        damping: Motion.isleHoverDamping
        target: 0 // YEMI-Shell: still
    }

    MorphSpring {
        id: peek
        springBack: true
        response: Motion.islePeekResponse
        damping: Motion.islePeekDamping
        target: 0
    }

    Timer {
        id: peekHold
        interval: Motion.islePeekHoldMs
        onTriggered: peek.target = 0
    }

    function bump() {
        peek.target = 1;
        peekHold.restart();
    }

    Connections {
        target: Emergence
        function onLaunched() { if (win.mine) win.bump(); }
    }

    property bool pressed: false

    MorphSpring {
        id: press
        springBack: true
        response: Motion.isleTapResponse
        damping: Motion.isleTapDamping
        target: 0 // YEMI-Shell: still
    }

    readonly property bool throbbing:
        win.hub.kind === "alarm"
        || (win.hub.kind === "remind" && !win.wide)
        || (win.hub.kind === "record" && !win.wide)

    property real throb: 0

    SequentialAnimation {
        running: win.throbbing && win.visible
        loops: Animation.Infinite
        paused: running && Stage.gaming
        alwaysRunToEnd: true
        onStopped: win.throb = 0

        NumberAnimation {
            target: win; property: "throb"
            to: 1; duration: Motion.isleThrobMs * 0.42
            easing.type: Easing.OutCubic
        }
        NumberAnimation {
            target: win; property: "throb"
            to: 0; duration: Motion.isleThrobMs * 0.58
            easing.type: Easing.InOutSine
        }
    }

    MorphSpring {
        id: squash
        springBack: true
        response: Motion.isleSquashResponse
        damping: Motion.isleSquashDamping
        epsilon: 0.002
        target: 0 // YEMI-Shell: still
    }

    readonly property bool hearing:
        IslandConfig.s("pulse") && win.hub.miniMedia && !pill.compactMedia && win.visible
        && win.mine && !win.asleep
    onHearingChanged: win.hearing ? Cava.hold() : Cava.release()
    Component.onDestruction: {
        IslandBus.setExpanded(win.modelData.name,false)
        if (win.hearing)
            Cava.release();
        if (win.voicing)
            MicLevel.release();
        win.hub.hold(win.modelData.name, false);
    }

    readonly property bool powerQuiet: win.hub.kind === "power" || win.hub.kind === "low" || win.hub.kind === "bt" || win.hub.kind === "net" || win.hub.kind === "vpn"
    readonly property real edgeAlpha:
        Math.min(1, IslandConfig.s("borderAlpha") / 100
                    + (win.hearing ? 0.10 + 0.85 * win.beat : 0)
                    + (win.voicing ? 0.12 + 0.85 * voice.value : 0))

    readonly property bool voicing:
        IslandConfig.s("micRim") && win.mine && win.visible
        && win.hub.callState === "live"
    onVoicingChanged: win.voicing ? MicLevel.hold() : MicLevel.release()

    MorphSpring {
        id: voice
        springBack: true
        response: 0.16
        damping: 0.78
        epsilon: 0.002
        target: win.voicing ? MicLevel.level : 0
    }

    readonly property bool magnetOn:
        false /* YEMI-Shell: still (nor asks where the pointer is, six times a second) */ && win.mine && win.visible && !win.wide
        && !win.blocked && !win.asleep
    property bool near: false

    onMagnetOnChanged: if (!win.magnetOn) win.unpull()

    function unpull() {
        win.near = false;
        magX.target = 0;
        magY.target = 0;
        magP.target = 0;
    }

    function aim(gx, gy) {
        const x = gx - win.modelData.x;
        const y = gy - win.modelData.y;
        const hw = surface.width / 2;
        const hh = surface.height / 2;
        const cx = stage.x + stage.head + hw;
        const cy = stage.y + hh;
        const dx = x - cx;
        const dy = y - cy;
        const ox = Math.max(0, Math.abs(dx) - hw);
        const oy = Math.max(0, Math.abs(dy) - hh);
        const d = Math.hypot(ox, oy);
        const reach = Motion.isleMagnetReach;
        win.near = d < reach * 2.2;
        let p = d >= reach ? 0 : 1 - d / reach;
        p = p * p * (3 - 2 * p);
        const lx = Math.max(-1, Math.min(1, dx / (hw + reach)));
        const ly = Math.max(-1, Math.min(1, dy / (hh + reach)));
        magX.target = lx * p * Motion.isleMagnetPull;
        magY.target = Math.max(-0.3, ly) * p * Motion.isleMagnetPull * 0.7;
        magP.target = p;
    }

    MorphSpring { id: magX; springBack: true; response: 0.42; damping: 0.55; epsilon: 0.01 }
    MorphSpring { id: magY; springBack: true; response: 0.42; damping: 0.55; epsilon: 0.01 }
    MorphSpring { id: magP; springBack: true; response: 0.36; damping: 0.62; epsilon: 0.002 }

    Socket {
        id: cursorSock
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/"
              + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/.socket.sock"
        parser: SplitParser {
            splitMarker: ""
            onRead: (data) => {
                const m = data.split(",");
                cursorSock.connected = false;
                if (m.length < 2 || !win.magnetOn)
                    return;
                const gx = parseFloat(m[0]);
                const gy = parseFloat(m[1]);
                if (!isNaN(gx) && !isNaN(gy))
                    win.aim(gx, gy);
            }
        }
        onConnectedChanged: {
            if (cursorSock.connected) {
                cursorSock.write("cursorpos");
                cursorSock.flush();
            }
        }
    }

    Timer {
        interval: win.near ? 33 : 160
        repeat: true
        running: win.magnetOn
        onTriggered: if (!cursorSock.connected) cursorSock.connected = true
    }

    MorphSpring {
        id: drift
        springBack: true
        response: 0.30
        damping: 0.52
        epsilon: 0.002
        target: 0
    }

    Timer {
        id: driftHold
        interval: 90
        onTriggered: drift.target = 0
    }

    Connections {
        target: win.hub
        function onDeskMoved(dir) {
            if (!win.mine || !win.visible)
                return;
            drift.target = dir;
            driftHold.restart();
        }
    }

    // YEMI-Shell: lining
    NotchLining.NotchLining {
        id: lining
        still: NativeSettings.ShellMotion.motionScale === 0 || Stage.gaming || !IslandConfig.s("shimmer")
        rest: win.mine && win.visible && !pill.message && !win.wide && !win.opened && !win.seeking && !win.dashboardRequested && !win.dashboardCover
              && win.flipKind === "" && !flip.up && !desk.up && !gauge.up && tune.grow === 0 && flip.ready && LiningJs.home(surface.width, surface.height, win.closedSize)
    }
    Connections { target: win.hub; function onFlashed(kind) { lining.ask(kind) } }
    Connections { target: tune; function onOpenedChanged() { if (tune.opened) lining.ask("music") } }

    property bool chiming: false
    property real chimeGlow: 0

    SystemClock {
        id: hourClock
        precision: SystemClock.Minutes
        onDateChanged: {
            if (hourClock.date.getMinutes() === 0 && win.mine && win.visible)
                chimeRun.restart();
        }
    }

    function chime() { chimeRun.restart(); }

    SequentialAnimation {
        id: chimeRun
        ScriptAction { script: win.chiming = true }
        NumberAnimation { target: win; property: "chimeGlow"; to: 1; duration: 700; easing.type: Easing.InOutSine }
        NumberAnimation { target: win; property: "chimeGlow"; to: 0; duration: 1900; easing.type: Easing.InOutSine }
        ScriptAction { script: win.chiming = false }
    }

    Connections {
        target: win.hub
        function onChimed() { if (win.mine) win.chime(); }
    }

    property real shakeX: 0

    SequentialAnimation {
        id: shakeRun
        readonly property int step: Motion.isleShakeMs / 7
        NumberAnimation { target: win; property: "shakeX"; to: -Motion.isleShakePx;        duration: shakeRun.step; easing.type: Easing.OutQuad }
        NumberAnimation { target: win; property: "shakeX"; to:  Motion.isleShakePx * 0.85; duration: shakeRun.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: win; property: "shakeX"; to: -Motion.isleShakePx * 0.62; duration: shakeRun.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: win; property: "shakeX"; to:  Motion.isleShakePx * 0.40; duration: shakeRun.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: win; property: "shakeX"; to: -Motion.isleShakePx * 0.22; duration: shakeRun.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: win; property: "shakeX"; to:  Motion.isleShakePx * 0.08; duration: shakeRun.step; easing.type: Easing.InOutQuad }
        NumberAnimation { target: win; property: "shakeX"; to: 0;                          duration: shakeRun.step; easing.type: Easing.OutQuad }
    }

    Connections {
        target: win.hub
        function onShook() {
            // YEMI-Shell: still
        }
        function onSparked() {
            if (IslandConfig.s("sparks") && win.mine)
                sparks.play();
        }
    }

    readonly property bool restful:
        IslandConfig.s("sleep") && win.hub.kind === "clock"
        && !win.hub.miniMedia && win.hub.leftKind === ""
        && !win.hovering && !win.wide && !win.hub.pinned
        && !(IslandConfig.s("privacy") && Privacy.active && !(NativeSettings.PrivacyPreferences.hideFullscreen && Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen))

    property bool asleep: false
    onRestfulChanged: if (!win.restful) win.asleep = false

    Timer {
        interval: IslandConfig.s("sleepSec") * 1000
        running: win.restful && !win.asleep && win.visible
        onTriggered: win.asleep = true
    }

    MorphSpring {
        id: doze
        target: win.asleep ? 1 : 0
    }

    property real breath: 0

    SequentialAnimation {
        running: win.asleep && win.visible
        loops: Animation.Infinite
        paused: running && Stage.gaming
        onStopped: win.breath = 0
        NumberAnimation {
            target: win; property: "breath"
            to: 1; duration: Motion.isleDozeMs / 2
            easing.type: Easing.InOutSine
        }
        NumberAnimation {
            target: win; property: "breath"
            to: 0; duration: Motion.isleDozeMs / 2
            easing.type: Easing.InOutSine
        }
    }

    Item {
        id: suck
        anchors.fill: parent

        property string src: ""
        property real lift: 0
        property real t: 0
        property real flare: 0
        property real speed: 0
        property real lastT: 0
        readonly property bool on: suck.src !== ""
        visible: suck.on

        property real ex: suck.width / 2
        property real ey: 14
        property real ew: 92
        property real eh: 28

        readonly property real aspect: shotImg.status === Image.Ready && shotImg.implicitHeight > 0
            ? shotImg.implicitWidth / shotImg.implicitHeight : 16 / 9
        readonly property real sh: Math.min(180, 330 / suck.aspect)
        readonly property real sw: suck.sh * suck.aspect
        readonly property real sy: suck.ey + suck.eh / 2 + 40 + suck.sh / 2

        Connections {
            target: win.hub
            function onShotFly(path) {
                if (!win.lead || (!win.visible && !IslandConfig.s("idleAutoHide")) || !win.atTop || win.blocked)
                    return;
                suck.src = "file://" + path;
                suck.speed = 0;
                suck.lastT = 0;
                suckRun.restart();
            }
        }

        SequentialAnimation {
            id: suckRun
            ScriptAction { script: { suck.t = 0; suck.lift = 0; suck.flare = 1; } }
            ParallelAnimation {
                NumberAnimation {
                    target: suck; property: "lift"
                    from: 0; to: 1; duration: Motion.isleSuckLiftMs
                    easing.type: Easing.OutCubic
                }
                NumberAnimation {
                    target: suck; property: "flare"
                    from: 1; to: 0; duration: Motion.isleSuckLiftMs
                    easing.type: Easing.InOutSine
                }
            }
            NumberAnimation {
                target: suck; property: "t"
                from: 0; to: 1
                duration: Motion.isleSuckMs - Motion.isleSuckLiftMs
                easing.type: Easing.InBack
                easing.overshoot: 1.1
            }
            ScriptAction { script: suck.src = "" }
        }

        FrameAnimation {
            running: suck.on
            onTriggered: {
                const r = surface.mapToItem(suck, 0, 0);
                const q = surface.mapToItem(suck, surface.width, surface.height);
                suck.ew = q.x - r.x;
                suck.eh = q.y - r.y;
                suck.ex = r.x + suck.ew / 2;
                suck.ey = r.y + suck.eh / 2;
                const dt = Math.max(0.001, frameTime);
                const a = 1 - Math.exp(-dt / 0.033);
                suck.speed += (Math.abs(suck.t - suck.lastT) / dt - suck.speed) * a;
                suck.lastT = suck.t;
                suckGoo.applySync();
            }
        }

        readonly property real cy: Motion.mix(suck.sy, suck.ey, suck.t)
        readonly property real grow: 0.86 + 0.14 * suck.lift
        readonly property real dw: Math.max(4, Motion.mix(suck.sw + 10, suck.eh * 0.8,
                                                          Math.pow(suck.t, 0.8)) * suck.grow)
        readonly property real dh: Math.max(4, Motion.mix(suck.sh + 10, suck.eh * 0.8,
                                                          Math.pow(suck.t, 1.4)) * suck.grow)
        readonly property real stretch: Math.min(0.35, suck.speed * 0.04)

        Item {
            id: suckField
            visible: suck.on
            x: suck.ex - Math.max(suck.sw, suck.ew) / 2 - 60
            y: 0
            width: Math.max(suck.sw, suck.ew) + 120
            height: suck.sy + suck.sh / 2 + 40

            Item {
                property bool isBlob: true
                x: suck.ex - suck.ew / 2 - suckField.x
                y: suck.ey - suck.eh / 2
                width: suck.ew
                height: suck.eh
            }

            Item {
                property bool isBlob: true
                readonly property real blobScaleX: 1 - suck.stretch * 0.5
                readonly property real blobScaleY: 1 + suck.stretch
                x: suck.ex - suck.dw / 2 - suckField.x
                y: suck.cy - suck.dh / 2
                width: suck.dw
                height: suck.dh
            }
        }

        Blobs {
            id: suckGoo
            host: suckField
            visible: suck.on && count > 0
            opacity: Math.min(1, suck.lift * 1.6)
            fuse: 26
            corner: Math.min(18, stage.pillH / 2)
            stroke: 0
            shadow: false
            fillColor: win.bodyColor
            fillAlpha: IslandConfig.s("fill") / 100
            hoverColor: win.bodyColor
            hoverAlpha: IslandConfig.s("fill") / 100
            strokeAlpha: 0
        }

        RectangularShadow {
            visible: suck.on
            z: -1
            x: suck.ex - width / 2
            y: suck.cy - height / 2
            width: suck.dw * (1 - suck.stretch * 0.5)
            height: suck.dh * (1 + suck.stretch)
            radius: Math.min(18, height / 2)
            blur: 26
            color: Qt.rgba(1, 1, 1, (0.18 + 0.4 * suck.flare) * suck.lift * (1 - suck.t))
        }

        ClippingRectangle {
            visible: suck.on && opacity > 0.01
            readonly property real w: (suck.dw - 10) * (1 - suck.stretch * 0.5)
            readonly property real h: (suck.dh - 10) * (1 + suck.stretch)
            x: suck.ex - w / 2
            y: suck.cy - h / 2
            width: Math.max(1, w)
            height: Math.max(1, h)
            radius: Math.min(13, height / 2)
            color: "transparent"
            opacity: suck.lift * (1 - Math.max(0, Math.min(1, (suck.t - 0.55) / 0.35)))

            Image {
                id: shotImg
                anchors.fill: parent
                source: suck.src
                fillMode: Image.PreserveAspectCrop
                asynchronous: false
                cache: false
                sourceSize.width: 520
                smooth: true
            }

            Rectangle {
                anchors.fill: parent
                color: "white"
                opacity: 0.85 * suck.flare
            }
        }
    }

    Item {
        id: comet
        anchors.fill: parent

        property var e: null
        property real lift: 0
        property real t: 0
        property real speed: 0
        property real lastT: 0

        readonly property bool on: comet.e !== null
        visible: comet.on

        readonly property real sw: 340
        readonly property real sh: 64
        readonly property real sx: comet.width - 24 - comet.sw / 2
        readonly property real sy: (Prefs.barAtTop ? 42 : 12) + comet.sh / 2

        property real ex: comet.width / 2
        property real ey: 14
        property real ew: 92
        property real eh: 28

        readonly property string icon: {
            const i = comet.e ? comet.e.icon || "" : "";
            return i === "" ? "" : i.startsWith("/") || i.startsWith("file:") || i.startsWith("image:")
                ? i : Quickshell.iconPath(i, true);
        }

        Connections {
            target: win.hub
            function onIncoming(e) {
                if (!win.lead || (!win.visible && !IslandConfig.s("idleAutoHide")) || !win.atTop || win.blocked)
                    return;
                comet.e = e;
                comet.lastT = 0;
                comet.speed = 0;
                cometRun.restart();
            }
            function onAbsorbed() {
                if (win.mine)
                    win.bump();
            }
        }

        SequentialAnimation {
            id: cometRun
            ScriptAction { script: { comet.t = 0; comet.lift = 0; } }
            NumberAnimation {
                target: comet; property: "lift"
                from: 0; to: 1; duration: Motion.isleCometLiftMs
                easing.type: Easing.OutCubic
            }
            NumberAnimation {
                target: comet; property: "t"
                from: 0; to: 1
                duration: Motion.isleCometMs - Motion.isleCometLiftMs - 20
                easing.type: Easing.InQuad
            }
            ScriptAction { script: comet.e = null }
        }

        FrameAnimation {
            running: comet.on
            onTriggered: {
                const r = surface.mapToItem(comet, 0, 0);
                const q = surface.mapToItem(comet, surface.width, surface.height);
                comet.ew = q.x - r.x;
                comet.eh = q.y - r.y;
                comet.ex = r.x + comet.ew / 2;
                comet.ey = r.y + comet.eh / 2;
                const dt = Math.max(0.001, frameTime);
                const a = 1 - Math.exp(-dt / 0.033);
                comet.speed += (Math.abs(comet.t - comet.lastT) / dt - comet.speed) * a;
                comet.lastT = comet.t;
                cometGoo.requestSync();
            }
        }

        readonly property real u: comet.t
        readonly property real kx: Motion.mix(comet.sx, comet.ex, 0.55)
        readonly property real ky: comet.sy + 46
        function px(u) {
            return (1 - u) * (1 - u) * comet.sx + 2 * (1 - u) * u * comet.kx + u * u * comet.ex;
        }
        function py(u) {
            return (1 - u) * (1 - u) * comet.sy + 2 * (1 - u) * u * comet.ky + u * u * comet.ey;
        }
        readonly property real cx: comet.px(comet.u)
        readonly property real cy: comet.py(comet.u)

        readonly property real span: 0.2
        readonly property real thin: Math.max(0, Math.min(1, 1 - (comet.u - 0.5) / 0.4))
        readonly property int beads: 8
        readonly property real shrink: Math.pow(Math.max(0, Math.min(1, comet.u)), 1.3)
        readonly property real dw: Math.max(4, Motion.mix(comet.sw, comet.eh * 0.9, comet.shrink) * comet.lift)
        readonly property real dh: Math.max(4, Motion.mix(comet.sh, comet.eh * 0.82, Math.pow(Math.max(0, comet.u), 0.8)) * comet.lift)
        readonly property real stretch: Math.min(0.42, comet.speed * 0.05)

        Item {
            id: cometField
            visible: comet.on
            x: Math.max(0, comet.ex - comet.ew / 2 - 40)
            y: 0
            width: comet.width - cometField.x
            height: comet.sy + comet.sh / 2 + 70

            Item {
                property bool isBlob: true
                x: comet.ex - comet.ew / 2 - cometField.x
                y: comet.ey - comet.eh / 2
                width: comet.ew
                height: comet.eh
            }

            Repeater {
                model: comet.beads

                Item {
                    id: bead
                    required property int index
                    readonly property real f: (bead.index + 1) / (comet.beads + 1)
                    readonly property real at: Math.max(0, comet.u - comet.span * bead.f)
                    readonly property real cut: Math.max(0, Math.min(1,
                        comet.thin * 1.8 - bead.f * 0.8))
                    readonly property real d: Math.min(comet.dh * 0.8, 30)
                                              * (1 - bead.f * 0.72) * bead.cut * comet.lift
                    property bool isBlob: true
                    visible: bead.d > 1.5
                    x: comet.px(bead.at) - bead.d / 2 - cometField.x
                    y: comet.py(bead.at) - bead.d / 2
                    width: bead.d
                    height: bead.d
                }
            }

            Item {
                id: drop
                property bool isBlob: true
                readonly property real blobScaleX: 1 + comet.stretch
                readonly property real blobScaleY: 1 - comet.stretch * 0.55
                x: comet.cx - comet.dw / 2 - cometField.x
                y: comet.cy - comet.dh / 2
                width: comet.dw
                height: comet.dh
            }
        }

        Blobs {
            id: cometGoo
            host: cometField
            visible: comet.on && count > 0
            fuse: 26
            corner: Math.min(18, stage.pillH / 2)
            stroke: 0
            shadow: false
            fillColor: win.bodyColor
            fillAlpha: IslandConfig.s("fill") / 100
            hoverColor: win.bodyColor
            hoverAlpha: IslandConfig.s("fill") / 100
            strokeAlpha: 0
        }

        RectangularShadow {
            visible: comet.on && comet.lift > 0.01
            x: comet.cx - width / 2
            y: comet.cy - height / 2
            width: comet.dw * (1 + comet.stretch)
            height: comet.dh * (1 - comet.stretch * 0.55)
            radius: Math.min(18, height / 2)
            blur: 18
            color: Colors.alpha(win.hub.notifTint, 0.45 * comet.lift * (1 - comet.shrink * 0.6))
            z: -1
        }

        Item {
            visible: comet.on && opacity > 0.01
            x: comet.cx - comet.dw / 2
            y: comet.cy - comet.dh / 2
            width: comet.dw
            height: comet.dh
            clip: true
            opacity: comet.lift * (1 - Math.min(1, Math.max(0, comet.u) * 2.2))

            Row {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                spacing: 10

                IconImage {
                    width: 30
                    height: 30
                    anchors.verticalCenter: parent.verticalCenter
                    source: comet.icon
                    visible: comet.icon !== ""
                    asynchronous: true
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1

                    Text {
                        text: comet.e ? comet.e.app : ""
                        color: Colors.alpha(Colors.fg, 0.55)
                        font.family: Fonts.display
                        font.features: { "tnum": 1 }
                        font.pixelSize: 10
                    }
                    Text {
                        width: comet.sw - 74
                        text: comet.e ? comet.e.summary : ""
                        color: Colors.fg
                        font.family: Fonts.display
                        font.features: { "tnum": 1 }
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                }
            }
        }
    }

    Item {
        id: stage
        readonly property real workspaceReserve: workspaceSelector.item && workspaceSelector.width>0 ? (workspaceSelector.width+12)*workspaceSelector.item.displayProgress:0
        Loader {
            id:workspaceSelector
            active:false // YEMI-Shell: no workspace dots (rosa's always-on indicator is removed; the owner's pop-up shows a switch)
            width:item ? item.implicitWidth:0
            height:stage.pillH
            sourceComponent:ShelfVisual.WorkspaceIndicators {
                output:win.modelData
                maximumWidth:Math.max(0,win.width*.35)
                compact:win.sideActivitiesVisible && !win.wide && !win.seeking
                    && !win.dashboardRequested && !win.dashboardCover
                    && Math.abs(morph.value)<.02 && Math.abs(seek.value)<.02
            }
        }


        // A secondary press is a command, not a drag-threshold tap. Keep its
        // grab until release, even when opening the dashboard changes geometry.
        MouseArea {
            objectName:'island-secondary-click'
            anchors.fill:parent
            z:1000
            acceptedButtons:Qt.RightButton
            preventStealing:true
            enabled:win.presentationWanted && !win.opened && !win.seeking
                    && IslandConfig.s("dashboardEnabled")
            onPressed:win.toggleDashboardFromPointer()
        }

        // YEMI-Shell: pop-ups taller
        property real pillH: win.closedSize.h // YEMI-Shell: size: a strip on it is as high as it is
        Behavior on pillH { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        readonly property int dotSize: stage.pillH
        readonly property int headSize:win.hub.leftKind === "voice" ? 24 : stage.dotSize
        readonly property int headGap:win.hub.leftKind === "voice" ? Math.min(6,stage.gapPx) : stage.gapPx
        readonly property int gapPx: IslandConfig.s("minimalGap")

        readonly property bool minimalOn:
            IslandConfig.s("minimal") && win.hub.miniMedia
            && (win.hub.kind !== "" && win.hub.kind !== "clock"
            && win.hub.kind !== "media" || win.besideMusic)

        readonly property bool leftOn:
            (IslandConfig.s("leftSlot") || win.hub.leftKind === "voice") && win.hub.leftKind !== ""

        readonly property real swallowed: Math.max(morph.value, seek.value)
        readonly property real detach: dotLife.value * (1 - stage.swallowed)*win.rightPhase
        readonly property real tail:
            stage.detach * (stage.gapPx + stage.dotSize)

        readonly property real headDetach:
            slotLife.value * (1 - stage.swallowed)*win.leftPhase
        readonly property real head:
            stage.workspaceReserve + stage.headDetach * (stage.headGap + stage.headSize)

        readonly property real dotShow: stage.detach

        readonly property real gap: (1 - win.hang) * stage.freeGap
        readonly property int freeGap: win.inBar
            ? Math.max(4, Math.round(
                ((IslandConfig.besideBar ? BarSize.LINE : BarConfig.s("barHeight", win.modelData.name))
                 - stage.pillH) / 2))
            : IslandConfig.s("offsetY")

        width: stage.head + surface.width + stage.tail
        height: surface.height

        anchors.top: win.atTop ? parent.top : undefined
        anchors.bottom: win.atTop ? undefined : parent.bottom
        readonly property real dozeDrop:
            Math.max(doze.value, fold.value) * (stage.pillH - Motion.isleDozeSize) / 2

        anchors.topMargin: win.atTop ? stage.gap + stage.dozeDrop : 0
        anchors.bottomMargin: win.atTop ? 0 : stage.gap + stage.dozeDrop

        // Conditional opposing anchors can temporarily stretch the stage and
        // discard its width binding when alignment changes. Keep one x owner.
        readonly property real desiredX:IslandConfig.s("align")==="left" ? 16+IslandConfig.s("offsetX")
            : IslandConfig.s("align")==="right" ? parent.width-width-16+IslandConfig.s("offsetX")
            : IslandConfig.s("offsetX")+(IslandConfig.s("centerMode")==="pill"
                ? parent.width/2-surface.width/2-stage.head : (parent.width-width)/2)
        x:Math.max(4,Math.min(parent.width-width-(privacy.on ? 22:4),stage.desiredX))


        opacity: win.presentationProgress * birth.value * Math.min(1,idleVisibility.progress*4) * 1
        scale: (0.90 + 0.10 * birth.value) * (1 + 0.22 * win.breath * doze.value) // YEMI-Shell: still: only its first appearance and its sleep


        transform: [
            Scale {
                origin.x:stage.head+surface.width/2
                origin.y:stage.height/2
                xScale:win.corePhase
                yScale:.25+.75*win.corePhase
            }
        ]

        Connections {
            target: surface
            function onXChanged() { goo.requestSync(); }
            function onYChanged() { goo.requestSync(); }
            function onWidthChanged() { goo.requestSync(); }
            function onHeightChanged() { goo.requestSync(); }
        }

        Connections {
            target: dot
            function onXChanged() { goo.requestSync(); }
            function onScaleChanged() { goo.requestSync(); }
            function onVisibleChanged() { goo.requestSync(); }
        }

        Connections {
            target: task
            function onXChanged() { goo.requestSync(); }
            function onScaleChanged() { goo.requestSync(); }
            function onVisibleChanged() { goo.requestSync(); }
        }

        Connections {
            target: win
            function onVisibleChanged() {
                if (win.visible)
                    goo.requestSync();
            }
        }

        Component.onCompleted: goo.requestSync()

        ArtTint {
            id: artTint
            x: stage.head + 4
            y: 4
            fallback: Colors.accent
        }

        ArtTint {
            id: callTint
            x: stage.head + 4
            y: 4
            source: win.hub.callIconUrl
            fallback: Colors.accent
        }

        ArtTint {
            id: iconTint
            x: stage.head + 4
            y: 4
            source: win.hub.notifIconUrl
            fallback: win.hub.notifTint
        }

        RectangularShadow {
            id: aura

            readonly property real power:
                IslandConfig.s("glowAlpha") / 100
                * (0.55 + 0.45 * morph.value + 0.55 * win.beat
                   + 0.6 * peek.value + 0.5 * win.throb
                   + 0.9 * win.breath * doze.value
                   + 1.1 * voice.value + 0.35 * magP.value)

            x: surface.x
            y: surface.y - surface.corner * win.hang // YEMI-Shell: notch glow (its top corners off-screen)
            width: surface.width
            height: surface.height + surface.corner * win.hang
            radius: surface.corner
            blur: 14 + 16 * morph.value + 8 * win.beat + 10 * voice.value
            spread: -1 + 3 * win.beat + 3 * voice.value
            offset.y: 2 + 4 * morph.value
            color: Colors.alpha(win.tint, Math.min(0.9, aura.power))
            visible: win.wideKind!=="media" && !win.droppyCompact && !win.liftPop && IslandConfig.s("glow") && aura.power > 0.005 && !win.hub.voiceSide && !pill.compactMedia
            opacity: birth.value

            Behavior on color { ColorAnimation { duration: Motion.slow } }
        }

        Rectangle {
            id: ring

            property real grow: 0

            x: surface.x - ring.grow
            y: surface.y - Motion.mix(ring.grow * 0.72, 4, win.hang) // YEMI-Shell: no top line (off the screen)
            width: surface.width + ring.grow * 2
            height: surface.height + ring.grow * 0.72 + Motion.mix(ring.grow * 0.72, 4, win.hang)
            radius: Math.min(height / 2, surface.corner + ring.grow)
            topLeftRadius: radius * (1 - win.hang)
            topRightRadius: radius * (1 - win.hang)
            color: "transparent"
            antialiasing: true
            border.width: 1.5
            border.color: Colors.alpha(win.tint, 0.9)
            opacity: 0
            visible: win.wideKind!=="media" && !win.droppyCompact && !win.liftPop && (opacity > 0.01)

            ParallelAnimation {
                id: ringRun
                NumberAnimation {
                    target: ring; property: "grow"
                    from: 0; to: 16; duration: 720
                    easing.type: Easing.OutCubic
                }
                SequentialAnimation {
                    NumberAnimation {
                        target: ring; property: "opacity"
                        from: 0; to: 0.75; duration: 90
                    }
                    NumberAnimation {
                        target: ring; property: "opacity"
                        to: 0; duration: 630
                        easing.type: Easing.OutQuad
                    }
                }
            }

            Connections {
                target: win.hub
                function onFlashKindChanged() {
                    if (win.hub.flashKind !== "" && IslandConfig.s("ripple"))
                        ringRun.restart();
                }
            }
        }

        Item {
            id: dropHost
            visible:!pill.newEvent
            readonly property int rest: win.wide && win.wideKind === "notif"
                ? Math.max(0, win.hub.notifTotal - win.hub.notifIndex - 1) : 0
            x: surface.x + surface.width / 2 - 60
            y: surface.y + surface.height - 16
            width: 120
            height: 80
            z: -1

            Item {
                property bool isBlob: true
                width: 70
                height: 12
                x: dropHost.width / 2 - width / 2
                y: 0
                visible: dropHost.rest > 0 || dropGoo.anyLeft
            }

            Repeater {
                model: 3
                Item {
                    id: drop
                    required property int index
                    property bool isBlob: true
                    property real k: dropHost.rest > drop.index && morph.value > 0.9 ? 1 : 0
                    Behavior on k { NumberAnimation { duration: 460; easing.type: Easing.OutCubic } }
                    readonly property real size: (13 - drop.index * 3.2) * drop.k
                    readonly property var fall: [20, 37, 51]

                    width: Math.max(0.1, drop.size)
                    height: Math.max(0.1, drop.size * 1.1)
                    x: dropHost.width / 2 - width / 2
                    y: 6 + (drop.fall[drop.index] - 6) * drop.k - drop.size / 2
                    visible: drop.size > 1
                    onYChanged: dropGoo.applySync()
                    onWidthChanged: dropGoo.applySync()
                    onVisibleChanged: dropGoo.applySync()
                }
            }

            Blobs {
                id: dropGoo
                readonly property bool anyLeft: dropGoo.count > 1
                host: dropHost
                visible: count > 1
                fuse: 14
                corner: 6
                stroke: 0
                shadow: false
                fillColor: win.bodyColor
                fillAlpha: IslandConfig.s("fill") / 100
                hoverColor: win.bodyColor
                hoverAlpha: IslandConfig.s("fill") / 100
                strokeAlpha: 0
            }
        }

        Blobs {
            id: goo
            host: stage
            visible: win.shape === 0 && !pill.newEvent && IslandConfig.s("goo") && count > 1 && !win.hub.voiceSide && !pill.compactMedia
            fuse: Math.max(6, stage.gapPx * 1.2)
            corner: surface.corner
            stroke: win.wideKind!=="media" && !win.droppyCompact && (IslandConfig.s("borderAlpha") > 0 || win.hearing || win.voicing) ? 1.5 : 0
            shadow: IslandConfig.s("shadow")
            shadowColor: win.wideKind!=="media" && !win.droppyCompact && !win.liftPop && IslandConfig.s("tintShadow")
                ? Colors.alpha(Qt.darker(win.tint, 1.8), 0.40)
                : Qt.rgba(0, 0, 0, 0.32)
            fillColor: win.bodyColor
            fillAlpha: IslandConfig.s("fill") / 100
            hoverColor: win.bodyColor
            hoverAlpha: IslandConfig.s("fill") / 100
            strokeColor: win.tint
            strokeAlpha: win.droppyCompact || win.liftPop ? 0 : win.edgeAlpha // YEMI-Shell: power no edge
        }

        Item {
            id: surface

            readonly property real bareW:
                Math.max(Motion.mix(Motion.mix(pillWidth.value, wideSpan.value, morph.value), win.middleSize.w, flip.grow), Motion.mix(win.closedSize.w, win.middleSize.w, tune.grow))
            readonly property real bareH:
                Math.max(Motion.mix(Motion.mix(stage.pillH, wideTall.value, morph.value), win.middleSize.h, flip.grow), Motion.mix(win.closedSize.h, win.middleSize.h, tune.grow))
            readonly property real seekW:
                Motion.mix(surface.bareW, IslandBus.searchW, seek.value)
            readonly property real seekH:
                Motion.mix(surface.bareH, IslandBus.searchH, seek.value)

            readonly property real dot: Math.max(doze.value, fold.value)
            width: Math.round(Motion.mix(
                Motion.mix(stage.pillH, surface.seekW, birth.value),
                Motion.isleDozeSize, surface.dot))
            height: Math.round(Motion.mix(surface.seekH,
                                          Motion.isleDozeSize, surface.dot))

            readonly property real corner: NotchSize.corner(win.closedSize, win.shape > 0, surface.height, (flip.up || tune.grow > 0) && win.attachedNotch ? Motion.mix(win.middleSize.r, surface.ownCorner, Math.max(morph.value, seek.value)) : surface.ownCorner, Math.max(morph.value, seek.value, win.attachedNotch ? Math.max(flip.grow, tune.grow) : 0)) // YEMI-Shell: size
            readonly property real ownCorner:
                pill.newEvent ? (win.wide ? Math.min(30,surface.height/2):surface.height/2):win.wideKind==="voice" ? surface.height/2 : Math.min(IslandConfig.s("radius"), surface.height / 2)

            property bool isBlob: true

            anchors.left: stage.left
            anchors.leftMargin: stage.head
            anchors.top: stage.top

            Vec.Shape { // YEMI-Shell: size: the notch's top runs out into the screen's edge
                id: notchTop
                objectName: "notchTop"
                readonly property real r: win.closedSize.top
                visible: win.closedSize.top > 0.01 && plate.visible && opacity > 0.01
                opacity: 1 - surface.dot
                x: -r; width: surface.width + 2 * r; height: r
                preferredRendererType: Vec.Shape.CurveRenderer
                Vec.ShapePath {
                    strokeWidth: -1; fillColor: sheen.visible ? Qt.tint(plate.color, Colors.light(0.07 * sheen.strength)) : plate.color // the light on the notch goes on into it
                    PathQuad { x: notchTop.r; y: notchTop.r; controlX: notchTop.r; controlY: 0 }
                    PathLine { x: notchTop.r; y: 0 }
                    PathLine { x: 0; y: 0 }
                    PathMove { x: notchTop.width; y: 0 }
                    PathQuad { x: notchTop.width - notchTop.r; y: notchTop.r; controlX: notchTop.width - notchTop.r; controlY: 0 }
                    PathLine { x: notchTop.width - notchTop.r; y: 0 }
                    PathLine { x: notchTop.width; y: 0 }
                }
            }
            Rectangle {
                id: plate
                anchors.fill: parent
                visible: win.shape > 0 || pill.newEvent || !IslandConfig.s("goo") || goo.count <= 1 || win.hub.voiceSide || pill.compactMedia
                radius: surface.corner
                antialiasing: true
                color: Colors.alpha(win.bodyColor, IslandConfig.s("fill") / 100)
                topLeftRadius:radius * (1 - win.hang)
                topRightRadius:radius * (1 - win.hang)
                border.width: win.wideKind!=="media" && !win.droppyCompact && (IslandConfig.s("borderAlpha") > 0 || win.hearing || win.voicing) ? 1.5 : 0
                border.color: Colors.alpha(win.tint, win.liftPop ? 0 : win.edgeAlpha)

                Behavior on color { ColorAnimation { duration: Motion.base } }
                Behavior on border.color { ColorAnimation { duration: Motion.base } }
                Rectangle { // YEMI-Shell: no top line on the notch
                    visible: win.hang === 1 && plate.border.width > 0
                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                    anchors.leftMargin: plate.border.width; anchors.rightMargin: plate.border.width
                    height: plate.border.width + 0.5; color: plate.color
                }

                layer.enabled: IslandConfig.s("shadow")
                layer.effect: MultiEffect {
                    shadowEnabled:RenderPolicy.RenderingState.shadows && (true)
                    shadowColor: win.wideKind!=="media" && !win.droppyCompact && !win.liftPop && IslandConfig.s("tintShadow")
                        ? Colors.alpha(Qt.darker(win.tint, 1.8), 0.46)
                        : Colors.shadow(0.38)
                    shadowBlur: 0.62
                    shadowVerticalOffset: 4

                    Behavior on shadowColor {
                        ColorAnimation { duration: Motion.slow }
                    }
                }
            }

            Sheen {
                id: sheen; flatTop: win.hang // YEMI-Shell: size
                anchors.fill: parent
                visible: win.wideKind!=="media" && !pill.newEvent && IslandConfig.s("sheen")
                radius: surface.corner
                border: false
                grain: false
                strength: 0.6
            }

            IslandRim {
                visible:win.wideKind!=="media" && !pill.newEvent && !win.liftPop // YEMI-Shell: pop-ups quiet
                anchors.fill: parent
                radius: surface.corner
                flatTop: win.hang > 0.5 // YEMI-Shell: notch rim
                thickness: IslandConfig.s("rimWidth")
                tint: win.tint
                value: win.rimValue
                busy: win.rimBusy
                shimmer: win.ringing || win.hub.wallBusy || win.chiming || lining.on
                         || (Timers.anyRinging && IslandConfig.s("tide"))
                         || (IslandConfig.s("shimmer") && win.hub.taskLong
                             && win.hub.leftKind === "task" && win.hub.taskResult === "")
                shimmerMs: win.ringing ? 1800 : win.hub.wallBusy ? 2200
                         : win.chiming || lining.on ? 2600 : 5200
            }

            HoverHandler {
                onHoveredChanged: {
                    win.pointerIn = hovered;
                    if (hovered) pointerLeave.stop();
                    else pointerLeave.restart();
                }
            }

            WheelHandler {
                acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                onWheel: (ev) => {
                    // The last notification can disappear before ScrollEnd arrives.
                    if (ev.phase === Qt.ScrollEnd) win.notificationWheelUsed = false
                    if (win.hub.kind === 'notif' && !win.wide && !win.dashboardRequested && !win.dashboardCover) {
                        if (ev.phase === Qt.ScrollBegin) win.notificationWheelUsed = false
                        if (ev.phase === Qt.ScrollEnd) {win.notificationWheelUsed = false; return}
                        const upward = ev.pixelDelta.y || ev.angleDelta.y
                        if (upward > 0) {
                            if (ev.phase === Qt.NoScrollPhase || !win.notificationWheelUsed) win.dismissCompactNotification()
                            if (ev.phase !== Qt.NoScrollPhase) win.notificationWheelUsed = true
                            ev.accepted = true
                            return
                        }
                    }
                    const dy = ev.angleDelta.y;
                    if (win.wide && win.wideKind === "notif" && win.hub.notifTotal > 1
                        && !(dy > 0 && win.hub.notifIndex === 0)) {
                        const now = Date.now();
                        if (now - win.wheelAt < 240)
                            return;
                        win.wheelAt = now;
                        win.hub.scrollNotif(dy < 0 ? 1 : -1);
                        return;
                    }
                    if (dy > 0 && win.wide) {
                        win.hub.mediaBig = false;
                        force.stop();
                        win.forced = false;
                        win.hushed = true;
                        win.bump();
                    }
                }
            }

            DragHandler {
                target:null
                enabled:win.hub.kind==='notif' && !win.wide && !win.blocked && !win.dashboardRequested && !win.dashboardCover && !win.seeking
                xAxis.enabled:false;yAxis.enabled:true;dragThreshold:4
                acceptedButtons:Qt.LeftButton
                property real releaseOffset:0
                readonly property real dismissDistance:Math.max(4,Math.min(8,pill.height*.2))
                onTranslationChanged:if(active)releaseOffset=activeTranslation.y
                onActiveChanged:{if(active)releaseOffset=0;else if(releaseOffset < -dismissDistance)win.dismissCompactNotification()}
            }
            TapHandler {
                acceptedButtons:Qt.LeftButton
                property bool handledPress:false
                onPressedChanged: {
                    win.pressed=pressed
                    if(!pressed)return
                    // Leave notification swipes and expanded controls to their own handlers.
                    if(win.restMicCam && NativeSettings.MicCam.overMute(point.scenePosition)){handledPress=true;QsSvc.Audio.toggleMicMute();return} // YEMI-Shell: Mute on the camera/mic face
                    if(win.restDnd && pill.hitsDndOff(point.scenePosition)){handledPress=true;Dnd.turnOff();return} // YEMI-Shell: Turn off on the Do Not Disturb face
                    if(win.restAwake && pill.hitsAwakeOff(point.scenePosition)){handledPress=true;NativeSettings.KeepAwake.turnOff();return} // YEMI-Shell: Turn off on the Stay awake face
                    if(win.restWaiting && pill.hitsWaitingClear(point.scenePosition)){handledPress=true;NativeSettings.Waiting.clear();return} // YEMI-Shell: Clear on the waiting face
                    if(win.restRecord && Recorder.overStop(point.scenePosition)){handledPress=true;Recorder.stop();return} // YEMI-Shell: Stop on the recording face
                    if(tune.press(point.scenePosition)){handledPress=true;return} // YEMI-Shell: notch tune: pause and next
                    handledPress=!win.opened && win.hub.kind!=="notif" && !win.seeking
                    if(handledPress)win.expandCompactActivity()
                }
                onTapped: (eventPoint, button) => {
                    if(handledPress)return
                    if(win.hub.kind==="low"){win.openHomeFromLow();return} // YEMI-Shell: low battery tap
                    if(win.hub.kind==="meeting" && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return}
                    if(win.hub.kind==="tray"){win.dashboardRequested=true;NativeSettings.ShelfState.reveal(6);return}
                    if (win.wide) {
                        if (VoiceCalls.incoming) VoiceCalls.dismissIncoming();
                        win.hub.voicePeek = false;
                        win.hub.pinned = false;
                        win.forced = false;
                        win.hushed = true;
                        force.stop();
                    } else if (win.wideKind !== "") {
                        win.hushed = false;
                        win.forced = true;
                    }
                    win.bump();
                }
            }

            TapHandler {
                enabled:win.opened
                acceptedButtons: Qt.RightButton
                onPressedChanged:if(pressed)win.toggleDashboardFromPointer()
            }

            ShelfVisual.ShelfRoundedSurface {
                id:activityClip
                anchors.fill: parent
                radius: surface.corner
                topLeftRadius:radius * (1 - win.hang)
                topRightRadius:radius * (1 - win.hang)
                color: "transparent"
                opacity: Math.max(0, 1 - surface.dot * 1.6)
                visible: opacity > 0.01

                Rectangle {
                    id: gloss

                    readonly property real span:
                        Math.max(64, parent.width * 0.34)

                    width: gloss.span
                    height: parent.height * 2.4
                    anchors.verticalCenter: parent.verticalCenter
                    rotation: 16
                    transformOrigin: Item.Center
                    opacity: 0
                    visible: win.wideKind!=="media" && !win.droppyCompact && (opacity > 0.01)

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: "transparent" }
                        GradientStop {
                            position: 0.5
                            color: Colors.alpha(Colors.fg,
                                                Motion.isleGlossAlpha)
                        }
                        GradientStop { position: 1.0; color: "transparent" }
                    }

                    SequentialAnimation {
                        id: shine
                        ParallelAnimation {
                            NumberAnimation {
                                target: gloss; property: "x"
                                from: -gloss.span
                                to: surface.width + gloss.span
                                duration: Motion.isleGlossMs
                                easing.type: Easing.Bezier
                                easing.bezierCurve: Motion.isleContent
                            }
                            SequentialAnimation {
                                NumberAnimation {
                                    target: gloss; property: "opacity"
                                    to: 1
                                    duration: Motion.isleGlossMs * 0.25
                                }
                                NumberAnimation {
                                    target: gloss; property: "opacity"
                                    to: 0
                                    duration: Motion.isleGlossMs * 0.75
                                }
                            }
                        }
                    }

                    Connections {
                        target: win
                        function onWideChanged() {
                            if (win.wide && IslandConfig.s("sheen"))
                                shine.restart();
                        }
                    }
                }

                Item {
                    id: tide
                    anchors.fill: parent

                    readonly property var t: Timers.soonest
                    readonly property bool want: IslandConfig.s("tide")
                        && IslandConfig.on("timer") && Timers.anyRunning
                        && (!win.wide || win.wideKind === "timer") && !win.big
                        && win.hub.flashKind === "" && !win.seeking
                    property real heat: tide.t && tide.t.running && Timers.left(tide.t) <= 10 ? 1 : 0
                    Behavior on heat { NumberAnimation { duration: 900; easing.type: Easing.InOutSine } }
                    PhaseHold { active: tide.visible; slow: true }
                    readonly property real level: {
                        Phase.ts;
                        const t = tide.t;
                        if (!t || !t.running || t.total <= 0)
                            return 0;
                        return Math.max(0, Math.min(1, (t.endsAt - Date.now()) / (t.total * 1000)));
                    }

                    property real k: tide.want ? 1 : 0
                    Behavior on k {
                        NumberAnimation { duration: 700; easing.type: Easing.InOutCubic }
                    }

                    visible: !win.droppyCompact && (tide.k > 0.005)
                    readonly property real phase: Phase.ts / 4.2 * Math.PI * 2
                    readonly property real quick: Phase.ts / 1.5 * Math.PI * 2

                    readonly property color hue: Colors.accentAlt

                    Water {
                        anchors.fill: parent
                        opacity: tide.k
                        level: tide.height * Math.max(0.04, tide.level) * tide.k
                        phase1: tide.phase
                        amp1: 1.3
                        waves1: 1.2
                        phase2: tide.quick
                        amp2: 1.1 * tide.heat
                        waves2: 2.05
                        nearColor: tide.hue
                        nearAlpha: 0.30 + 0.20 * tide.heat
                        farColor: Qt.darker(tide.hue, 1.8)
                        farAlpha: 0.22
                        crestColor: Qt.lighter(tide.hue, 1.4)
                        crestAlpha: 0.55
                        crestWidth: 1.2
                    }
                }

                Rectangle {
                    id: tidePulse
                    anchors.fill: parent
                    radius: surface.corner
                    topLeftRadius: radius * (1 - win.hang) // YEMI-Shell: notch pulse
                    anchors.topMargin: -4 * win.hang // YEMI-Shell: no top line (clipped above)
                    topRightRadius: radius * (1 - win.hang)
                    color: "transparent"
                    antialiasing: true
                    border.width: 2
                    border.color: Colors.alpha(Qt.lighter(Colors.bad, 1.15), 0.85)
                    property real p: 0
                    readonly property bool on: IslandConfig.s("tide") && Timers.anyRinging
                    visible: !win.droppyCompact && (tidePulse.p > 0.01)
                    opacity: tidePulse.p
                    SequentialAnimation on p {
                        running: tidePulse.on
                        loops: Animation.Infinite
                        paused: running && Stage.gaming
                        NumberAnimation { to: 1; duration: 520; easing.type: Easing.OutCubic }
                        NumberAnimation { to: 0.12; duration: 900; easing.type: Easing.InOutSine }
                    }
                    onOnChanged: if (!tidePulse.on) tidePulse.p = 0
                }

                Item {
                    id: liquid
                    anchors.fill: parent

                    property real level: 0
                    property real k: 0
                    property real phase: 0

                    visible: !win.droppyCompact && (liquid.k > 0.005)
                    readonly property real surfaceY:
                        liquid.height * (1 - liquid.level * liquid.k)
                    readonly property real amp: 2.6 * liquid.k

                    NumberAnimation on phase {
                        running: liquid.visible
                        loops: Animation.Infinite
                        paused: running && Stage.gaming
                        from: 0
                        to: Math.PI * 2
                        duration: 900
                    }

                    SequentialAnimation {
                        id: pour
                        NumberAnimation {
                            target: liquid; property: "k"
                            from: 0; to: 1; duration: 620
                            easing.type: Easing.OutCubic
                        }
                        PauseAnimation { duration: 700 }
                        NumberAnimation {
                            target: liquid; property: "k"
                            to: 0; duration: 700
                            easing.type: Easing.InCubic
                        }
                    }

                    Connections {
                        target: win.hub
                        function onPoured(level) {
                            if (!IslandConfig.s("liquid") || !win.mine)
                                return;
                            liquid.level = Math.max(0.12, Math.min(1, level));
                            pour.restart();
                        }
                    }

                    Water {
                        anchors.fill: parent
                        level: liquid.height - liquid.surfaceY
                        phase1: liquid.phase
                        amp1: liquid.amp
                        waves1: 1.5
                        nearColor: Colors.good
                        nearAlpha: 0.55
                        farColor: Qt.darker(Colors.good, 1.6)
                        farAlpha: 0.45
                        crestColor: Qt.lighter(Colors.good, 1.5)
                        crestAlpha: 0.85
                        crestWidth: 1.4
                    }
                }

                Item {
                    id: glint
                    anchors.fill: parent
                    visible: !win.droppyCompact && (IslandConfig.s("glint"))

                    function clamp(v) { return Math.max(0, Math.min(1, v)); }

                    readonly property real grow: glint.clamp(pillWidth.velocity / 520)
                    readonly property real down: glint.clamp(morph.velocity / 4)
                    readonly property real eastward:
                        glint.clamp(drift.velocity / 7 + glint.grow)
                    readonly property real westward:
                        glint.clamp(-drift.velocity / 7 + glint.grow)
                    readonly property color ink: Qt.lighter(win.tint, 1.45)
                    readonly property real depth: Math.min(16, height * 0.42)
                    readonly property real reach: Math.min(22, width * 0.18)

                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: glint.depth
                        opacity: 0.38 * glint.down
                        visible: opacity > 0.01
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: glint.ink }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.right: parent.right
                        width: glint.reach
                        opacity: 0.45 * glint.eastward
                        visible: opacity > 0.01
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: glint.ink }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.bottom: parent.bottom
                        anchors.left: parent.left
                        width: glint.reach
                        opacity: 0.45 * glint.westward
                        visible: opacity > 0.01
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: glint.ink }
                            GradientStop { position: 1.0; color: "transparent" }
                        }
                    }
                }

                Rectangle {
                    id: blot

                    property real size: 0

                    x: surface.width / 2
                       - Math.min(pill.eventW,
                                  Math.max(0, surface.width - 24 - pill.sideRoom * 2)) / 2
                       + pill.markW / 2 - blot.size / 2
                    y: surface.height / 2 - blot.size / 2
                    width: blot.size
                    height: blot.size
                    radius: blot.size / 2
                    color: win.tint
                    opacity: 0
                    visible: !win.droppyCompact && (opacity > 0.005)

                    ParallelAnimation {
                        id: blotRun
                        NumberAnimation {
                            target: blot; property: "size"
                            from: 0
                            to: Math.hypot(surface.width, surface.height) * 2.2
                            duration: 720
                            easing.type: Easing.OutCubic
                        }
                        SequentialAnimation {
                            NumberAnimation {
                                target: blot; property: "opacity"
                                to: 0.22; duration: 90
                            }
                            NumberAnimation {
                                target: blot; property: "opacity"
                                to: 0; duration: 630
                                easing.type: Easing.InQuad
                            }
                        }
                    }

                    Connections {
                        target: win.hub
                        function onFlashKindChanged() {
                            if (win.hub.flashKind !== "" && IslandConfig.s("blot") && win.mine)
                                blotRun.restart();
                        }
                        function onWallDone(tone) {
                            if (win.mine)
                                blotRun.restart();
                        }
                    }
                }

                Rectangle {
                    id: shutter
                    anchors.fill: parent
                    color: "white"
                    opacity: 0
                    visible: win.wideKind!=="media" && !win.droppyCompact && (opacity > 0.01)

                    SequentialAnimation {
                        id: shutterRun
                        NumberAnimation {
                            target: shutter; property: "opacity"
                            to: 0.9; duration: 60
                        }
                        NumberAnimation {
                            target: shutter; property: "opacity"
                            to: 0; duration: 520
                            easing.type: Easing.OutCubic
                        }
                    }

                    Connections {
                        target: win.hub
                        function onSnapped() {
                            if (win.mine)
                                shutterRun.restart();
                        }
                    }
                }

                IslandSand {
                    anchors.fill: parent
                    readonly property var tm: Timers.soonest
                    readonly property bool want: !pill.newEvent && IslandConfig.on("timer") && Timers.anyRunning && (Timers.soonest && Timers.soonest.id === "stopwatch" ? QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer) === "off"
                        && !IslandConfig.s("tide")
                        && !win.seeking && (!win.wide || win.wideKind === "timer")
                    level: want && tm ? Timers.progress(tm) : 0
                    hot: want && tm ? Timers.left(tm) <= 10 : false
                    tint: Colors.accentAlt
                    live: opacity > 0.01
                    opacity: want ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 700; easing.type: Easing.InOutSine } }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: surface.corner
                    color: "white"
                    opacity: pill.newEvent ? 0:0.16 * win.chimeGlow
                    visible: opacity > 0.003
                }

                NotchRest.DndBack {
                    objectName: "dndBack"
                    held: Dnd.held
                    anchors.fill: parent
                    opacity: pill.dndSky && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                NotchRest.AwakeBack {
                    objectName: "awakeBack"
                    anchors.fill: parent
                    level: pill.awakeLevel
                    opacity: pill.awakeCoffee && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                NotchRest.HeatBack {
                    objectName: "heatBack"
                    anchors.fill: parent
                    temp: QsSvc.Heat.temp
                    opacity: pill.hotShown && QsSingletons.Flags.islandRestHot === "embers" && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                // YEMI-Shell: charge faces away (in place of id: chargeBack)
                NotchRest.TimerBack {
                    id: timerBack
                    objectName: "timerBack"
                    anchors.fill: parent
                    liquid: QsSingletons.Flags.islandRestTimer === "liquid"
                    level: Timers.soonest ? Timers.progress(Timers.soonest) : 0
                    urgent: pill.timerUrgent
                    opacity: pill.timerShown && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                }
                IslandPill {
                    id: pill
                    fixedSize: win.closedSize // YEMI-Shell: size
                    faceSide: QsSvc.BarControls.opened && QsSvc.BarControls.screen === win.modelData.name ? "right" : "" // YEMI-Shell: face
                    activityDemo:win.hub.demo
                    activityContext:win.hub.shelfActivity || ({title:win.hub.kind==="download" ? win.hub.downloadPath:win.hub.taskLine,result:win.hub.kind==="download" ? win.hub.downloadPhase:win.hub.taskResult})
                    activityNotification:({title:win.hub.notifSummary,appName:win.hub.notifApp,body:win.hub.notifBody,image:win.hub.notifImage,icon:win.hub.notifIconUrl,count:win.hub.notifCount,messages:win.hub.notifMsgs})
                    anchors.centerIn: parent
                    height: stage.pillH
                    maxWidth: surface.width
                    notifApp: win.hub.notifApp
                    notifIconUrl: win.hub.notifIconUrl
                    clipImage: win.hub.flashKind === "shot" && win.hub.shotPath !== ""
                        ? "file://" + win.hub.shotPath : win.hub.clipImage
                    deskDir: win.hub.deskDir

                    tint: win.tint
                    mediaTint: win.mediaTint
                    beat: win.beat
                    readonly property bool gta: win.hub.flashKind === "" && win.hub.kind === "gta"
                    readonly property bool talk: win.hub.flashKind === "" && win.hub.kind === "call"
                    flashKind: gta ? "gta" : talk ? "call" : win.hub.flashKind
                    flashGlyph: gta ? "󰔛" : talk ? "󰏲" : win.hub.flashGlyph
                    flashText: gta ? win.hub.gtaShort
                             : talk ? (win.hub.callState === "live" ? win.hub.callClock
                                                                    : (win.hub.call ? win.hub.call.name : ""))
                             : win.hub.flashKind==="shot" ? "":win.hub.flashText
                    flashFraction: gta || talk ? -1 : win.hub.flashFraction
                    kind: win.hub.kind
                    stacked: win.hub.stacked
                    songToo: win.hub.miniMedia
                    miniMedia: win.hub.miniMedia && !stage.minimalOn && win.hub.kind !== "voice" && !(win.hub.voiceSide && IslandConfig.s("voiceLayout") === "minimized")

                    readonly property real bigFade: {
                        const k = Math.max(0, Math.min(1, (0.32 - morph.value) / 0.28));
                        return k * k * (3 - 2 * k);
                    }
                    opacity: flip.covers || desk.covers || gauge.covers ? 0 : win.bigMotion && !win.seeking ? pill.bigFade
                           : win.wide || win.seeking ? 0 : 1
                    scale: win.wide || win.seeking ? 0.92 : 1
                    visible: !flip.hides && !tune.hides && !desk.hides && !gauge.hides && !hiddenEventReveal.blank && win.hub.kind!=="shot" && opacity > 0.01 && !win.suppressIdleClock

                    transform: Translate {
                        y: win.wide || win.seeking ? -7 : 0
                        Behavior on y {
                            NumberAnimation {
                                duration: win.wide || win.seeking ? Motion.isleHideMs
                                                   : Motion.isleRevealMs
                                easing.type: Easing.Bezier
                                easing.bezierCurve: Motion.isleContent
                            }
                        }
                    }

                    Behavior on opacity {
                        enabled: !win.bigMotion
                        SequentialAnimation {
                            PauseAnimation {
                                duration: win.wide || win.seeking ? 0 : Motion.isleRevealDelay
                            }
                            NumberAnimation {
                                duration: win.wide || win.seeking ? Motion.isleHideMs
                                                   : Motion.isleRevealMs
                                easing.type: Easing.Bezier
                                easing.bezierCurve: Motion.isleContent
                            }
                        }
                    }
                    Behavior on scale {
                        SequentialAnimation {
                            PauseAnimation {
                                duration: win.wide || win.seeking ? 0 : Motion.isleRevealDelay
                            }
                            NumberAnimation {
                                duration: win.wide || win.seeking ? Motion.isleHideMs
                                                   : Motion.isleRevealMs
                                easing.type: Easing.Bezier
                                easing.bezierCurve: Motion.isleContent
                            }
                        }
                    }
                }

                NotchFlip.FlipMessage {
                    id: flip
                    objectName: "flipMessage"
                    anchors.fill: parent
                    kind: win.flipKind
                    demo: win.hub.demo.power || null
                    ready: win.visible && win.presentationWanted && win.presentationProgress > 0.98 && idleVisibility.progress > 0.98 && birth.value > 0.98
                    busy: win.wide || win.seeking || win.dashboardRequested || win.dashboardCover || (pill.message && win.flipKind === "")
                    notch: win.attachedNotch
                    h: win.closedSize.h
                    still: NativeSettings.ShellMotion.motionScale === 0
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    stage: win.bodyColor
                }

                NotchTune.NotchTune {
                    id: tune
                    objectName: "notchTune"
                    anchors.fill: parent
                    opacity: keep * pill.opacity
                    playing: win.hub.miniMedia
                    there: Media.has || win.hub.miniMedia
                    free: pill.musicFree && !stage.minimalOn && !flip.covers && !desk.up && !gauge.up && win.flipKind === ""
                    script: pill.musicShown && pill.faceUp
                    ready: flip.ready
                    wide: win.wide || win.seeking || win.dashboardRequested || win.dashboardCover
                    held: win.pointerIn
                    lively: pill.closedBot.moving
                    still: flip.still
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    title: Media.title
                    artist: Media.artist
                    art: NativeSettings.MprisState.artUrl || Media.art // the full-size cover when there is one
                    tint: win.mediaTint
                    canNext: Media.canNext
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    onToggled: Media.toggle()
                    onSkipped: Media.next()
                }

                NotchDesk.NotchDesk {
                    id: desk
                    objectName: "notchDesk"
                    anchors.fill: parent
                    free: !pill.message && !stage.minimalOn && !win.wide && !win.seeking && !win.dashboardRequested && !win.dashboardCover && win.flipKind === "" && !flip.up && tune.grow === 0
                    ready: flip.ready
                    still: flip.still
                    actor: QsSingletons.Flags.islandBot
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    Connections { target: win.hub; function onDeskTurned(from, to, dir) { if (win.mine) desk.ask(from, to, dir) } }
                }

                NotchLevel.NotchLevel {
                    id: gauge
                    objectName: "notchLevel"
                    anchors.centerIn: parent
                    width: win.closedSize.w
                    height: win.closedSize.h
                    on: win.hub.flashKind === "osd"
                    free: !stage.minimalOn && !win.wide && !win.seeking && !win.dashboardRequested && !win.dashboardCover && win.flipKind === "" && (on || !pill.message && !desk.up)
                    ready: flip.ready
                    still: flip.still
                    easy: LevelJs.easy({ saver: QsSvc.PowerAlerts.saving, battery: QsSvc.PowerAlerts.present && !QsSvc.PowerAlerts.plugged, pct: QsSvc.PowerAlerts.pct,
                                         speed: NativeSettings.RenderingState.motionScale, loops: NativeSettings.RenderingState.options.ambientAnimations })
                    actor: QsSingletons.Flags.islandBot
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    Connections { target: win.hub; function onFlashed(kind) { if (kind === "osd") gauge.ask() } }
                }

                IslandSearch {
                    anchors.fill: parent
                    active: win.seeking
                    tint: win.tint
                    opacity: win.seeking ? Math.min(1, Math.max(0, (seek.value - 0.45) * 2.2)) : 0
                    visible: opacity > 0.01
                    Behavior on opacity {
                        enabled: !win.seeking
                        NumberAnimation { duration: 120 }
                    }
                }

                IslandBody {
                    anchors.centerIn:parent
                    width:Math.max(0,(["media","notif"].includes(win.wideKind) ? wideSpan.target:parent.width)-24)
                    height:Math.max(0,(win.wideKind === "media" ? wideTall.target:parent.height)-24)
                    id: body
                    kind: win.wideKind
                    activityContext:pill.activityContext
                    tint: win.tint
                    wide: win.opened
                    big: win.big
                    opacity: {
                        if(!win.opened || win.dashboardCover)return 0;
                        const k = Math.max(0, Math.min(1, (morph.value - 0.6) / 0.3));
                        return k * k * (3 - 2 * k);
                    }
                    notifSummary: win.hub.notifSummary
                    notifBody: win.hub.notifBody
                    notifApp: win.hub.notifApp
                    notifImage: win.hub.notifImage
                    notifIcon: win.hub.notifIcon
                    notifCount: win.hub.notifCount
                    notifMsgs: win.hub.notifMsgs
                    notifCritical: win.hub.notifCritical
                    notifLive: win.hub.notifLive
                    notifTools: win.notifTools
                    notifReplying: win.replying
                    notifNear: win.hovering
                    onNotifReply: (on) => win.hub.replyOn = on ? win.modelData.name : ""
                    onNotifDone: win.hub.doneNotif()
                    onNotifScroll: (step) => win.hub.scrollNotif(step) // YEMI-Shell: notif pop
                    onNotifClear: { for (const e of win.hub.notifStack) NativeSettings.Waiting.read(e.live && e.live.appName || e.app, e.live && e.live.summary || e.summary); win.hub.dropNotif(); win.hub.dismiss() }
                    notifPage: win.hub.notifIndex
                    notifTotal: win.hub.notifTotal
                    call: win.hub.call
                    onCallAccept: win.hub.acceptCall()
                    onCallDecline: win.hub.declineCall()
                    clipImage: win.hub.clipImage
                    clipText: win.hub.flashKind === "clip" ? win.hub.flashText : ""
                    demo: win.hub.demo
                    cmd: win.hub.cmd
                    cmdTook: win.hub.cmdTook
                    shotPath: win.hub.shotPath
                    skyInfo: win.hub.skyInfo
                    onFocusWin: (w) => {
                        win.hub.focusWindow(w);
                        win.hub.dismiss();
                    }
                    onDismissed: win.hub.dismiss()
                }

                Item {
                    id: hero
                    anchors.fill: parent

                    Connections{target:win;function onDashboardCoverChanged(){if(win.dashboardCover)hero.release()}function onPresentationWantedChanged(){if(!win.presentationWanted)hero.release()}}
                    property string mode: ""
                    property Item src: null
                    property Item dst: null
                    property bool back: false
                    property real land: 0
                    property string glyph: ""
                    property string image: ""
                    property color hue: win.tint
                    property bool waiting: false

                    property real fx: 0
                    property real fy: 0
                    property real fw: 0
                    property real fh: 0
                    property real tx: 0
                    property real ty: 0
                    property real tw: 0
                    property real th: 0
                    property real fr: 0
                    property real tr: 0

                    readonly property real t: heroRun.value
                    readonly property real k: Math.max(0, Math.min(1, hero.t))

                    MorphSpring {
                        id: heroRun
                        response: 0.50
                        damping: win.bigMotion ? 0.92 : 0.70
                        closeMs: 300
                        softClose: true
                        target: 0
                    }

                    function rectOf(it) {
                        const a = it.mapToItem(hero, 0, 0);
                        const b = it.mapToItem(hero, it.width, it.height);
                        return { x: a.x, y: a.y, w: b.x - a.x, h: b.y - a.y };
                    }

                    function pick() {
                        const k = win.wideKind;
                        if (k === "media")
                            return pill.miniMedia ? { mode: "art", src: pill.artItem } : null;
                        if (!pill.flashing || pill.flashKind !== k)
                            return null;
                        if (k === "osd" || k === "desk" || k === "keys")
                            return null;
                        if (k === "notif")
                            return { mode: win.hub.notifIconUrl !== "" ? "icon" : "letter",
                                     src: pill.markItem };
                        if (pill.thumbFlash)
                            return { mode: "thumb", src: pill.markItem };
                        return { mode: "glyph", src: pill.markItem };
                    }

                    function veil(on) {
                        if (!hero.src)
                            return;
                        if (hero.src === pill.artItem)
                            pill.artVeil = on ? 0 : 1;
                        else
                            pill.markVeil = on ? 0 : 1;
                    }

                    function release() {
                        if (hero.dst)
                            hero.dst.opacity = 1;
                        hero.veil(false);
                        hero.src=null;hero.dst=null;heroRun.settle(0);
                        hero.mode = "";
                        hero.waiting = false;
                        hero.land = 0;
                        landRun.stop();
                        giveUp.stop();
                    }

                    function launch() {
                        hero.release();
                        if (!IslandConfig.s("hero") || !win.lead || win.dashboardCover || !win.opened)
                            return;
                        const p = hero.pick();
                        if (!p || !p.src)
                            return;
                        hero.src = p.src;
                        hero.mode = p.mode;
                        hero.back = false;
                        hero.dst = null;
                        hero.glyph = pill.flashGlyph;
                        hero.image = p.mode === "thumb" ? pill.clipImage : "";
                        hero.hue = win.tint;
                        hero.fr = p.mode === "art" ? hero.src.width * 0.3
                                : p.mode === "glyph" ? hero.src.height * 0.3
                                : hero.src.height * 0.32;
                        heroRun.settle(0);
                        hero.track();
                        hero.veil(true);
                        hero.waiting = true;
                        giveUp.restart();
                        hero.seek();
                    }

                    function seek() {
                        if (!hero.waiting)
                            return;
                        const d = body.heroItem;
                        if (d) {
                            hero.waiting = false;
                            giveUp.stop();
                            hero.dst = d;
                            d.opacity = 0;
                            hero.tr = body.heroRadius >= 0 ? body.heroRadius
                                    : d.rad !== undefined ? d.rad
                                    : d.radius !== undefined ? d.radius
                                    : d.height * 0.28;
                            hero.track();
                            heroRun.target = 1;
                        } else if (body.cardReady) {
                            hero.release();
                        }
                    }

                    function recall() {
                        if(win.dashboardCover || !win.presentationWanted){hero.release();return}
                        if (hero.mode !== "" && hero.back)
                            return;
                        const midway = hero.mode !== "" && !hero.waiting;
                        landRun.stop();
                        if (!IslandConfig.s("hero") || !win.lead || !hero.dst || !hero.src) {
                            hero.release();
                            return;
                        }
                        const p = hero.pick();
                        if (!p || p.src !== hero.src) {
                            hero.release();
                            return;
                        }
                        hero.mode = p.mode;
                        hero.back = true;
                        hero.land = 0;
                        hero.dst.opacity = 0;
                        hero.veil(true);
                        hero.track();
                        if (!midway)
                            heroRun.settle(1);
                        heroRun.target = 0;
                    }

                    function track() {
                        if (hero.src) {
                            const a = hero.rectOf(hero.src);
                            hero.fx = a.x; hero.fy = a.y; hero.fw = a.w; hero.fh = a.h;
                        }
                        if (hero.dst && hero.dst.parent) {
                            const b = hero.rectOf(hero.dst);
                            hero.tx = b.x; hero.ty = b.y; hero.tw = b.w; hero.th = b.h;
                        } else if (!hero.dst) {
                            hero.tx = hero.fx; hero.ty = hero.fy;
                            hero.tw = hero.fw; hero.th = hero.fh;
                        }
                    }

                    Timer {
                        id: giveUp
                        interval: 420
                        onTriggered: hero.release()
                    }

                    Connections {
                        target: body
                        function onHeroItemChanged() {
                            if (hero.waiting) {
                                hero.seek();
                                return;
                            }
                            if (hero.mode !== "" && !hero.back && hero.dst !== body.heroItem)
                                hero.release();
                        }
                        function onCardReadyChanged() { hero.seek(); }
                    }

                    Connections {
                        target: win
                        function onOpenedChanged() {
                            if (win.opened)
                                hero.launch();
                            else
                                hero.recall();
                        }
                    }

                    FrameAnimation {
                        running: hero.mode !== "" && win.visible
                        onTriggered: {
                            hero.track();
                            if (hero.waiting)
                                return;
                            if (!hero.back) {
                                if (!landRun.running && hero.land === 0
                                    && heroRun.value > 0.96 && Math.abs(heroRun.velocity) < 1.2)
                                    landRun.restart();
                            } else if (!heroRun.running && heroRun.value <= 0.001) {
                                hero.release();
                            }
                        }
                    }

                    NumberAnimation {
                        id: landRun
                        target: hero; property: "land"
                        from: 0; to: 1; duration: 170
                        easing.type: Easing.InOutSine
                        onFinished: hero.release()
                    }
                    onLandChanged: if (hero.dst && hero.mode !== "") hero.dst.opacity = hero.land

                    readonly property real fcx: hero.fx + hero.fw / 2
                    readonly property real fcy: hero.fy + hero.fh / 2
                    readonly property real tcx: hero.tx + hero.tw / 2
                    readonly property real tcy: hero.ty + hero.th / 2
                    readonly property real u: hero.t
                    readonly property real cx:
                        (1 - u) * (1 - u) * hero.fcx + 2 * (1 - u) * u * hero.tcx + u * u * hero.tcx
                    readonly property real cy:
                        (1 - u) * (1 - u) * hero.fcy + 2 * (1 - u) * u * hero.fcy + u * u * hero.tcy
                    readonly property real w: Motion.mix(hero.fw, hero.tw, hero.t)
                    readonly property real h: Motion.mix(hero.fh, hero.th, hero.t)
                    readonly property real r: Math.max(0, Math.min(Math.min(hero.w, hero.h) / 2,
                                                       Motion.mix(hero.fr, hero.tr, hero.k)))

                    RectangularShadow {
                        visible: flyer.visible && hero.k > 0.02 && hero.k < 0.98
                        x: flyer.x
                        y: flyer.y
                        width: flyer.width
                        height: flyer.height
                        radius: hero.r
                        blur: 14
                        spread: 1
                        color: Colors.alpha(hero.hue, 0.55 * Math.sin(Math.PI * hero.k))
                    }

                    Item {
                        id: flyer
                        visible: hero.mode !== "" && !hero.waiting && hero.w > 1
                        x: hero.cx - hero.w / 2
                        y: hero.cy - hero.h / 2
                        width: hero.w
                        height: hero.h
                        opacity: 1 - hero.land

                        Rectangle {
                            anchors.fill: parent
                            visible: hero.mode === "glyph" || hero.mode === "letter"
                            radius: hero.r
                            antialiasing: true
                            opacity: hero.mode === "letter" ? 1 : hero.k
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Qt.lighter(hero.hue, 1.22) }
                                GradientStop { position: 1.0; color: Qt.darker(hero.hue, 1.55) }
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: hero.mode === "glyph"
                            text: hero.glyph
                            font.family: Fonts.glyph
                            font.pixelSize: Math.max(8, Math.round(Motion.mix(14, hero.th * 0.46, hero.k)))
                            color: Qt.rgba(Motion.mix(hero.hue.r, 1, hero.k),
                                           Motion.mix(hero.hue.g, 1, hero.k),
                                           Motion.mix(hero.hue.b, 1, hero.k), 1)
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: hero.mode === "letter"
                            text: NotifHistory.appLetter(win.hub.notifApp)
                            color: "white"
                            font.family: Fonts.display
                            font.features: { "tnum": 1 }
                            font.pixelSize: Math.max(8, Math.round(parent.height * 0.45))
                            font.weight: Font.Bold
                        }

                        ClippingRectangle {
                            anchors.fill: parent
                            visible: hero.mode === "art" || hero.mode === "thumb" || hero.mode === "icon"
                            radius: hero.r
                            color: hero.mode === "art" ? Colors.alpha(win.mediaTint, 0.28) : "transparent"

                            Image {
                                anchors.fill: parent
                                visible: hero.mode === "art" && Media.art !== ""
                                source: hero.mode === "art" ? Media.art : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 160
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: hero.mode === "art" && Media.art === ""
                                text: "󰎈"
                                color: win.mediaTint
                                font.family: Fonts.glyph
                                font.pixelSize: Math.max(8, parent.width * 0.55)
                            }

                            Image {
                                anchors.fill: parent
                                visible: hero.mode === "thumb"
                                source: hero.mode === "thumb" ? hero.image : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                                sourceSize.width: 160
                            }

                            IconImage {
                                anchors.fill: parent
                                visible: hero.mode === "icon"
                                source: hero.mode === "icon" ? win.hub.notifIconUrl : ""
                                asynchronous: true
                            }

                            Image {
                                anchors.fill: parent
                                visible: hero.mode === "icon" && win.hub.notifImage !== ""
                                opacity: hero.k
                                source: hero.mode === "icon" ? win.hub.notifImage : ""
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                sourceSize.width: 84
                            }
                        }
                    }
                }

            }
        }

        Item {
            id: trail
            anchors.fill: parent
            readonly property bool collapsing: !win.wide && !win.opened && !win.hub.demoWide
                && win.wideKind !== "media" && win.hub.kind !== "media" && !win.bigMotion
                && IslandConfig.s("trail") && win.visible
                && ((morph.running && morph.velocity < 0) || (pillWidth.running && pillWidth.velocity < 0 && pillWidth.target < pillWidth.value))
            visible: trail.collapsing && trail.speed > 0.02

            readonly property real speed: Math.min(1,
                Math.abs(morph.velocity) / 3 + Math.abs(pillWidth.velocity) / 800)

            property var samples: []
            property bool chasing: false
            property var echoA: ({ w: 0, h: 0 })
            property var echoB: ({ w: 0, h: 0 })

            readonly property bool moving: morph.running || pillWidth.running

            onCollapsingChanged: {
                trail.chasing = trail.collapsing
                if (!trail.collapsing) {
                    samples = []
                    echoA = echoB = { w: 0, h: 0 }
                }
            }

            function at(age, now) {
                const s = trail.samples;
                let pick = s[0];
                for (const p of s) {
                    if (now - p.at >= age)
                        pick = p;
                    else
                        break;
                }
                return pick;
            }

            FrameAnimation {
                running: trail.chasing && win.visible && IslandConfig.s("trail")
                onTriggered: {
                    const now = Date.now();
                    const s = trail.samples;
                    s.push({ at: now, w: surface.width, h: surface.height });
                    while (s.length > 2 && now - s[1].at > 100)
                        s.shift();
                    const a = trail.at(45, now);
                    const b = trail.at(90, now);
                    trail.echoA = { w: a.w, h: a.h };
                    trail.echoB = { w: b.w, h: b.h };
                    if (!trail.moving && b.w === surface.width && b.h === surface.height) {
                        trail.samples = [];
                        trail.chasing = false;
                    }
                }
            }

            Repeater {
                model: 2

                Rectangle {
                    required property int index
                    readonly property var e: index === 0 ? trail.echoA : trail.echoB

                    x: stage.head + surface.width / 2 - width / 2
                    y: surface.y
                    visible: width >= surface.width && height >= surface.height && (width > surface.width || height > surface.height)
                    width: Math.max(0, e.w)
                    height: Math.max(0, e.h)
                    radius: Math.min(IslandConfig.s("radius"), height / 2)
                    color: "transparent"
                    antialiasing: true
                    border.width: 1.2
                    border.color: Qt.lighter(win.tint, 1.3)
                    opacity: trail.speed * (index === 0 ? 0.55 : 0.28)
                }
            }
        }

        Repeater {
            id: waves
            model: 3

            Rectangle {
                id: wave
                required property int index
                property real grow: 0
                property color hue: win.hub.wallTone

                x: surface.x - wave.grow
                y: surface.y - wave.grow * 0.7
                width: surface.width + wave.grow * 2
                height: surface.height + wave.grow * 1.4
                radius: Math.min(height / 2, surface.corner + wave.grow)
                color: "transparent"
                antialiasing: true
                border.width: 2 - wave.index * 0.4
                border.color: Colors.alpha(wave.hue, 0.95)
                opacity: 0
                visible: opacity > 0.01

                SequentialAnimation {
                    id: waveRun
                    PauseAnimation { duration: 150 + wave.index * 210 }
                    ParallelAnimation {
                        NumberAnimation {
                            target: wave; property: "grow"
                            from: 0; to: 120 + wave.index * 30
                            duration: 1250
                            easing.type: Easing.OutCubic
                        }
                        SequentialAnimation {
                            NumberAnimation { target: wave; property: "opacity"; from: 0; to: 0.85 - wave.index * 0.18; duration: 110 }
                            NumberAnimation { target: wave; property: "opacity"; to: 0; duration: 1140; easing.type: Easing.OutQuad }
                        }
                    }
                }

                Connections {
                    target: win.hub
                    function onWallSpread(tone) {
                        if (!win.mine)
                            return;
                        wave.hue = tone;
                        waveRun.restart();
                    }
                    function onWallDone(tone) {
                        if (!win.mine || wave.index > 0)
                            return;
                        wave.hue = tone;
                        waveRun.restart();
                    }
                }
            }
        }

        IslandBurst {
            id: sparks
            visible:!pill.newEvent
            autoplay: false
            count: 14
            reach: 34
            delay: Motion.isleRevealDelay + 60
            tint: win.tint
            x: stage.head + surface.width / 2
               - Math.min(pill.eventW,
                          Math.max(0, surface.width - 24 - pill.sideRoom * 2)) / 2
               + pill.markW / 2
            y: surface.y + surface.height / 2
        }

        Item {
            id: dot

            property bool isBlob: true

            property real wobP: 1
            readonly property real wob: dot.wobP >= 1 ? 0
                : Math.exp(-4.2 * dot.wobP)
                  * Math.sin(dot.wobP * Math.PI * 3.5) * 0.22
            readonly property real blobScaleX: 1 + dot.wob
            readonly property real blobScaleY: 1 - dot.wob * 0.8
            onWobChanged: goo.requestSync()

            transform: Scale {
                origin.x: dot.width / 2
                origin.y: dot.height / 2
                xScale: dot.blobScaleX
                yScale: dot.blobScaleY
            }

            NumberAnimation {
                id: dotWob
                target: dot; property: "wobP"
                from: 0; to: 1; duration: 620
            }

            property bool armed: true
            Connections {
                target: dotLife
                function onValueChanged() {
                    if (dotLife.value < 0.4)
                        dot.armed = true;
                    else if (dot.armed && dotLife.value > 0.86
                             && IslandConfig.s("goo")) {
                        dot.armed = false;
                        dotWob.restart();
                    }
                }
            }

            width: stage.dotSize
            height: stage.dotSize
            x: stage.head + surface.width - stage.dotSize
               + stage.detach * (stage.gapPx + stage.dotSize)
            anchors.verticalCenter: surface.verticalCenter

            readonly property real swallow: 1 - stage.swallowed

            visible: stage.dotShow > 0.015
            scale: (0.4 + 0.6 * dotLife.value) * dot.swallow
            opacity: Math.min(1, dotLife.value * 1.6) * dot.swallow

            Rectangle {
                anchors.fill: parent
                visible: pill.newEvent || !IslandConfig.s("goo") || goo.count <= 0 || win.hub.voiceSide || pill.compactMedia
                radius: height / 2
                antialiasing: true
                color: Colors.alpha(win.bodyColor, IslandConfig.s("fill") / 100)
                border.width: win.wideKind!=="media" && !win.droppyCompact && IslandConfig.s("borderAlpha") > 0 ? 1 : 0
                border.color: Colors.alpha(win.tint,
                                           IslandConfig.s("borderAlpha") / 100)
            }

            IslandOrb {
                anchors.centerIn: parent
                size: Math.max(12, stage.dotSize - 6)
                tint: win.mediaTint
                live: dot.visible
            }
        }

        Item {
            id: task

            property bool isBlob: true

            property real wobP: 1
            readonly property real wob: task.wobP >= 1 || win.hub.leftKind === "voice" ? 0
                : Math.exp(-4.2 * task.wobP)
                  * Math.sin(task.wobP * Math.PI * 3.5) * 0.22
            readonly property real blobScaleX: 1 + task.wob
            readonly property real blobScaleY: 1 - task.wob * 0.8
            onWobChanged: goo.requestSync()

            transform: Scale {
                origin.x: task.width / 2
                origin.y: task.height / 2
                xScale: task.blobScaleX
                yScale: task.blobScaleY
            }

            NumberAnimation {
                id: taskWob
                target: task; property: "wobP"
                from: 0; to: 1; duration: 620
            }

            property bool armed: true
            Connections {
                target: slotLife
                function onValueChanged() {
                    if (slotLife.value < 0.4)
                        task.armed = true;
                    else if (task.armed && slotLife.value > 0.86
                             && IslandConfig.s("goo")) {
                        task.armed = false;
                        taskWob.restart();
                    }
                }
            }

            width: stage.headSize
            height: stage.headSize
            x: stage.head - stage.headDetach * (stage.headGap + stage.headSize)
            anchors.verticalCenter: surface.verticalCenter

            readonly property real swallow: 1 - stage.swallowed

            visible: stage.headDetach > 0.015
            scale: (0.4 + 0.6 * slotLife.value) * task.swallow
            opacity: Math.min(1, slotLife.value * 1.6) * task.swallow

            VoiceView { z:1; anchors.fill:parent; bubble:true; visible:win.hub.leftKind === "voice" }
            TapHandler { enabled:win.hub.leftKind === "voice"; onPressedChanged:if(pressed){win.hub.voicePeekMs=4000;win.hub.voicePeek=true} }
            readonly property color hue: {
                switch (win.hub.leftKind) {
                case "print": return Colors.accentAlt;
                case "remind": return Colors.warn;
                case "meeting": return Colors.good; // YEMI-Shell: meeting
                case "sys":
                    return Colors.mix(Colors.warn, Colors.bad,
                                      Math.max(0, Math.min(1, (win.hub.sysHeat - 0.75) / 0.2)));
                case "task":
                    return win.hub.taskResult === "ok" ? Colors.good
                         : win.hub.taskResult === "bad" ? Colors.bad
                         : Colors.accentAlt;
                case "download":
                    return win.hub.downloadPhase === "ok" ? Colors.good : Colors.accent;
                case "launch":
                    return win.hub.launchPhase === "ok" ? Colors.good
                         : win.hub.launchPhase === "bad" ? Colors.bad
                         : win.hub.launch && win.hub.launch.hue ? win.hub.launch.hue
                         : Colors.accent;
                }
                return Colors.accent;
            }

            Rectangle {
                anchors.fill: parent
                visible: win.shape > 0 /* YEMI-Shell: circle ground */ || pill.newEvent || !IslandConfig.s("goo") || goo.count <= 0 || win.hub.voiceSide || pill.compactMedia
                radius: height / 2
                antialiasing: true
                color: Colors.alpha(win.bodyColor, IslandConfig.s("fill") / 100)
                border.width: win.wideKind!=="media" && !win.droppyCompact && IslandConfig.s("borderAlpha") > 0 ? 1 : 0
                border.color: Colors.alpha(win.tint,
                                           IslandConfig.s("borderAlpha") / 100)
            }

            IslandSlot {
                anchors.centerIn: parent
                size: Math.max(14, stage.dotSize - 4)
                visible: win.hub.leftKind !== "voice"
                kind: win.hub.leftKind
                context:win.hub.leftKind=== "download" && win.hub.shelfActivity?.kind=== "download" ? win.hub.shelfActivity:({})
                tint: task.hue
                live: task.visible
                taskGlyph: win.hub.taskGlyph
                result: win.hub.leftKind === "launch"
                    ? (win.hub.launchPhase === "ok" || win.hub.launchPhase === "bad"
                       ? win.hub.launchPhase : "")
                    : win.hub.leftKind === "download"
                    ? (win.hub.downloadPhase === "ok" ? "ok" : "")
                    : win.hub.taskResult
                icon: win.hub.launch ? win.hub.launch.icon : ""
                load: win.hub.sysLoad
            }

            TapHandler {
                enabled: win.hub.leftKind === "sys"
                onTapped: IslandBus.sysOpen()
            }
            HoverHandler {
                enabled: win.hub.leftKind === "sys"
                cursorShape: Qt.PointingHandCursor
            }

            // YEMI-Shell: meeting: the badge joins the meeting
            TapHandler {
                enabled: win.hub.leftKind === "meeting" && QsSvc.Reminders.meeting !== null
                onTapped: Qt.openUrlExternally(QsSvc.Reminders.meeting.link)
            }
            HoverHandler {
                enabled: win.hub.leftKind === "meeting"
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: win.hub.leftKind === "remind" && Reminders.soon !== null
                onTapped: IslandBus.calendarAt(Reminders.soon.at)
            }
            HoverHandler {
                enabled: win.hub.leftKind === "remind"
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                enabled: win.hub.leftKind === "task" && win.hub.taskWin !== ""
                onTapped: win.hub.focusWindow(win.hub.taskWin)
            }
            HoverHandler {
                enabled: win.hub.leftKind === "task" && win.hub.taskWin !== ""
                cursorShape: Qt.PointingHandCursor
            }
        }

        Item {
            id: privacy
            parent:win.contentItem
            z:100
            // Track rendered bounds, not a cached central-pill width. Read the
            // animated inputs explicitly so mapToItem is evaluated every frame.
            readonly property point visualRight: {
                const edge=dot.visible && dot.opacity>0.01
                    ? Math.max(surface.x+surface.width,dot.x+dot.width/2+dot.width/2*dot.scale*Math.max(1,dot.blobScaleX))
                    : surface.x+surface.width;
                const cx=stage.width/2,cy=stage.height/2;
                const origin=stage.head+surface.width/2;
                const progress=win.corePhase;
                let px=origin+(edge-origin)*progress;
                let py=cy+(stage.pillH/2-cy)*(0.85+0.15*progress);
                return Qt.point(stage.x+cx+(px-cx)*stage.scale,stage.y+cy+(py-cy)*stage.scale);
            }

            readonly property point mainRight: {
                const edge=surface.x+surface.width;
                const cx=stage.width/2,cy=stage.height/2;
                const origin=stage.head+surface.width/2;
                const progress=win.corePhase;
                let px=origin+(edge-origin)*progress;
                let py=cy+(stage.pillH/2-cy)*(0.85+0.15*progress);
                return Qt.point(stage.x+cx+(px-cx)*stage.scale,stage.y+cy+(py-cy)*stage.scale);
            }

            readonly property bool hasActivity: win.hub.miniMedia || pill.compactMedia || pill.flashing || win.wide || win.seeking || stage.dotShow || stage.headDetach || !["", "clock"].includes(win.hub.kind)
            ShelfVisual.PrivacyPlacement {
                id: privacyPlacement
                active: true // YEMI-Shell: privacy dot outside (never beside the clock)
                insideX: privacy.mainRight.x - privacy.width - 10
                outsideX: privacy.visualRight.x + 8
                insideY: privacy.mainRight.y - privacy.height / 2
                outsideY: privacy.visualRight.y - privacy.height / 2
            }
            readonly property bool cam: Privacy.camera
            readonly property bool on:
                !(win.restMicCam && !pill.faceUp && !Privacy.screen && !Privacy.audio) && IslandConfig.s("privacy") && Privacy.active && !(NativeSettings.PrivacyPreferences.hideFullscreen && Hyprland.monitorFor(win.screen)?.activeWorkspace?.hasFullscreen)

            width: 5
            height: 5
            x: Math.min(win.width-width-4,Math.max(4,privacyPlacement.dotX+(1-win.privacyPhase)*14))
            y: privacyPlacement.dotY
            opacity:win.privacyPhase*activityOpacity
            scale: privacy.on ? 1 : 0
            property real activityOpacity:privacy.on && !win.privacyHandoff && (NativeSettings.PrivacyPreferences.showExpanded || (!win.wide && !win.seeking && Math.abs(morph.value) < 0.02 && Math.abs(seek.value) < 0.02)) ? 1:0
            Behavior on activityOpacity{NumberAnimation{duration:260;easing.type:Easing.OutCubic}}
            visible:opacity>0.005 && scale>0.01
            Behavior on scale { SpringAnimation { spring: 4; damping: 0.3; mass: 0.7; epsilon: 0.005 } }

            readonly property color hue: Privacy.indicatorColor

            RectangularShadow {
                anchors.fill: parent
                radius: width / 2
                visible:false
                blur: 0
                color: Colors.alpha(privacy.hue, 0.8)
            }

            // This rim belongs only to the island indicator, never the corner dot.
            Rectangle {
                anchors.fill: parent
                anchors.margins: -1
                radius: width / 2
                color: "black"
                antialiasing: true
            }
            Rectangle {
                anchors.fill: parent
                radius: width / 2
                antialiasing: true
                color: privacy.hue
                Behavior on color { ColorAnimation { duration: Motion.base } }
            }
        }
    }
}
