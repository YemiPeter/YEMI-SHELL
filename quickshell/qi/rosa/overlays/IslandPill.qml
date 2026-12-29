// From Quickintosh (GPL-3.0-or-later), rosa/overlays/IslandPill.qml @ assembled; see qi/NOTICE.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "../../island-shelf"
import QtQuick.Effects
import QtQuick.Shapes as Vec
import "../design"
import "../reusables"
import qs.qi.rosa.services
import qs.qi.services as Native
import "../../yemi/notchosd" as NotchOsd
import "../../yemi/notchpower" as NotchPower
import "../../yemi/notchbt" as NotchBt
import "../../yemi/notchbt/notchbt.js" as NotchBtJs
import qs.services as QsSvcBt
import "../../yemi/notchwifi" as NotchWifi
import "../../yemi/notchwifi/notchwifi.js" as NotchWifiJs
import "../../yemi/notchevents" as NotchEvents
import "../../yemi/notchrest" as NotchRest
import "../../../singletons" as QsSingletons
import Quickshell.Services.UPower as RestUP
import "../../yemi/notchrest/notchrest.js" as NotchRestJs
import "../../yemi/notchface" as NotchFace
import "../../yemi/bar/bar.js" as BarSize // YEMI-Shell: the bar's size
import "../../yemi/notchsize/size.js" as NotchSize // YEMI-Shell: the exact size
import "../../yemi/notchbot" as NotchBot

Item {
    id: pill
    ActivityData{id:eventData;kind:pill.flashing ? pill.flashKind:pill.kind;label:pill.flashText;fraction:pill.flashFraction;demo:pill.activityDemo;context:pill.activityContext;notification:pill.activityNotification}
    property var activityDemo:({})
    property var activityContext:({})
    property var activityNotification:({})
    readonly property bool newEvent:eventData.supported && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown // YEMI-Shell: no event pill under the timer face
    readonly property color eventTint:eventData.value.color || "white"
    NotchEvents.NotchEvent{id:eventSurface;objectName:'activity-compact'; /* YEMI-Shell: events */ interactive:false;anchors.centerIn:parent;activity:eventData.value;width:pill.width;height:pill.height;visible:pill.newEvent;onAction:(name,value)=>eventData.action(name)}


    property color tint: Colors.accent
    property string kind: ""
    property string flashKind: ""
    property string flashGlyph: ""
    property string flashText: ""
    property real flashFraction: -1
    property string notifApp: ""
    property string notifIconUrl: ""
    property string clipImage: ""
    property bool miniMedia: false
    property color mediaTint: Colors.accent
    property real beat: 0
    property int stacked: 0
    property int deskDir: 0
    property real maxWidth: 0

    readonly property Item markItem: mark
    readonly property Item artItem: miniArt
    property real markVeil: 1
    property real artVeil: 1

    readonly property bool flashing: pill.flashKind !== ""
    readonly property bool deskFlash: pill.flashKind === "desk"
    readonly property bool osdFlash: pill.flashKind === "osd"
    readonly property bool notifFlash: pill.flashKind === "notif"
    readonly property bool thumbFlash:
        (pill.flashKind === "clip" || pill.flashKind === "shot") && pill.clipImage !== ""

    readonly property bool compactMedia: pill.miniMedia && !pill.flashing && pill.kind !== "voice"
    readonly property int inner: Math.max(12, pill.height - 8)

    implicitHeight: height

    SystemClock { id: tick; precision: SystemClock.Minutes }

    readonly property int crabIdleSec: 90
    property bool userIdle: false
    readonly property bool crabOn: (IslandBus.crabDemo || (IslandConfig.s("interactionPreset")!=="droppy" && pill.userIdle && (pill.kind==="" || pill.kind==="clock"))) && pill.visible && !pill.flashing
                                   && !Stage.gaming && !Idle.screenOff && !IslandBus.locked
                                   && !Jarvis.active
    // YEMI-Shell: resting face (the time and the battery when nothing else is on the island)
    // YEMI-Shell: timer face (a countdown running while the island rests)
    readonly property bool timerShown: pill.kind === "timer" && !pill.flashing && QsSingletons.Flags.islandRestTimer !== "off"
        && !!Timers.soonest && Timers.soonest.total > 0 && Timers.soonest.id !== "stopwatch"
    readonly property bool timerUrgent: pill.timerShown && timerFace.urgent   // the window pulses the island red
    // YEMI-Shell: stopwatch face (a stopwatch running while the island rests)
    readonly property bool stopwatchShown: pill.kind === "timer" && !pill.flashing && QsSingletons.Flags.islandRestStopwatch !== "off"
        && !!Timers.soonest && Timers.soonest.id === "stopwatch"
    // YEMI-Shell: music face (a song playing while the island rests)
    // YEMI-Shell: meeting face (a meeting about to start while the island rests; before Pomodoro and music)
    readonly property bool meetingShown: QsSingletons.Flags.islandRestMeeting !== "off" && QsSvcBt.Reminders.meeting !== null
        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn
    // YEMI-Shell: pomodoro face (a Pomodoro running while the island rests; it comes before the music face)
    readonly property bool pomoShown: QsSingletons.Flags.islandRestPomodoro !== "off" && Native.PomodoroState.t.pomodoroRunning
        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn && !pill.meetingShown
    // YEMI-Shell: miccam face (an app using the camera or the mic while the island rests)
    readonly property bool micCamShown: Native.MicCam.shown && IslandConfig.s("privacy") && !pill.persistentIndicator
        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn && !pill.meetingShown && !pill.pomoShown
    readonly property bool musicShown: pill.compactMedia && !pill.micCamShown && !pill.recordShown && QsSingletons.Flags.islandRestMusic !== "off" && !pill.pomoShown && !pill.meetingShown
    readonly property bool restOn: QsSingletons.Flags.islandRestClock !== "off"
    // YEMI-Shell: progress face (a download, a copy or an update while the island rests)
    readonly property bool progressShown: Native.Progress.shown && !pill.hotShown && !pill.lowShown
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    // YEMI-Shell: dnd face (Do Not Disturb on while the island rests)
    readonly property bool dndShown: QsSingletons.Flags.islandRestDnd !== "off" && Dnd.resting && !pill.progressShown && !pill.hotShown && !pill.lowShown
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    readonly property bool dndSky: pill.dndShown && NotchRestJs.normDnd(QsSingletons.Flags.islandRestDnd) === "sky"
    function hitsDndOff(p) { return pill.dndShown && !pill.faceUp && !pill.netHeld && dndFace.hitsOff(p) }
    // YEMI-Shell: awake face (Stay awake on while the island rests)
    readonly property bool awakeShown: QsSingletons.Flags.islandRestAwake !== "off" && Native.KeepAwake.resting && !pill.progressShown && !pill.hotShown && !pill.lowShown && !pill.dndShown
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    readonly property real awakeLevel: awakeFace.level
    readonly property bool awakeCoffee: pill.awakeShown && NotchRestJs.normAwake(QsSingletons.Flags.islandRestAwake) === "coffee"
    function hitsAwakeOff(p) { return pill.awakeShown && !pill.faceUp && !pill.netHeld && awakeFace.hitsOff(p) }
    // YEMI-Shell: waiting face (notifications not seen yet while the island rests)
    readonly property bool waitingShown: QsSingletons.Flags.islandRestWaiting !== "off" && Native.Waiting.resting && !pill.netHeld && !pill.progressShown && !pill.hotShown && !pill.lowShown && !pill.dndShown && !pill.awakeShown
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    onWaitingShownChanged: Native.Waiting.onIsland(pill.waitingShown) // YEMI-Shell: waiting leaves
    function hitsWaitingClear(p) { return pill.waitingShown && !pill.faceUp && waitingFace.hitsClear(p) } // YEMI-Shell: under the held Wi-Fi strip nothing can be pressed
    // YEMI-Shell: charge face (plugged in while the island rests)
    readonly property var chargeInfo: chargeFace // YEMI-Shell: charge info
    readonly property bool chargeShown: QsSingletons.Flags.islandRestCharge !== "off" && !pill.waitingShown && !pill.progressShown && !pill.hotShown && !pill.dndShown && !pill.awakeShown && !RestUP.UPower.onBattery
        && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    // YEMI-Shell: low face (the charge faces on low battery while the island rests)
    readonly property bool lowShown: QsSingletons.Flags.islandRestLow !== "off" && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
        && NotchRestJs.isLow(Math.round(RestUP.UPower.displayDevice.percentage * 100), RestUP.UPower.onBattery)
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    // YEMI-Shell: heat face (running hot while the island rests)
    readonly property bool hotShown: QsSvcBt.Heat.hot
        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.lowShown && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
    // YEMI-Shell: record face (the screen being recorded while the island rests)
    readonly property bool recordShown: pill.kind === "record" && !pill.flashing && QsSingletons.Flags.islandRestRecord !== "off"
    // YEMI-Shell: two at once: a recording is a red dot by the time of what has the island
    property bool songToo: false
    readonly property bool recDot: Recorder.active && QsSingletons.Flags.islandRestRecord !== "off" && !pill.flashing
        && (pill.timerShown || pill.stopwatchShown || pill.pomoShown || pill.meetingShown)
    readonly property bool restShown: pill.restOn && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent && !pill.chargeShown && !pill.lowShown && !pill.hotShown && !pill.dndShown && !pill.awakeShown && !pill.progressShown && !pill.waitingShown
    // YEMI-Shell: face: what the resting island shows by itself: something the face has a script for, "" nothing, null anything else
    readonly property var faceOwn: QsSingletons.Flags.islandShowsTime || !pill.restOn || pill.netHeld ? null : pill.musicShown ? "music"
        : pill.dndShown ? "dnd" : pill.hotShown ? "hot" : pill.lowShown ? "low" : pill.micCamShown && Native.MicCam.info.mic ? "call"
        : pill.restShown && !restFace.batteryOn ? "" : null
    property var fixedSize: null             // YEMI-Shell: size: the closed island, given by the window
    readonly property bool message: pill.flashing || pill.netHeld || pill.newEvent || pill.kind === "voice"
    property string faceSide: ""             // "right" while the bar's controls are open on this screen
    readonly property bool faceUp: facePlayer.shown
    readonly property real faceRoom: BarSize.ISLAND - (pill.compactMedia ? 14 : 50)     // what the island adds around it
    readonly property bool timerRings: Timers.items.some(t => t.ringing && t.id !== "native-alarm")
    onTimerRingsChanged: if (!pill.timerRings) facePlayer.ask("timer")
    onNotifFlashChanged: if (!pill.notifFlash) facePlayer.ask("notification")
    NotchFace.FacePlayer {
        id: facePlayer
        own: pill.faceOwn
        side: pill.faceSide
        live: ({ music: pill.songToo, dnd: Dnd.resting, hot: QsSvcBt.Heat.hot, call: Native.MicCam.shown && Native.MicCam.info.mic === true,
            low: !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
                && NotchRestJs.isLow(Math.round(RestUP.UPower.displayDevice.percentage * 100), RestUP.UPower.onBattery) })
    }
    // YEMI-Shell: time place (the bar has the time: no clock on the island)
    readonly property bool hideClock: !QsSingletons.Flags.islandShowsTime || !IslandConfig.on("clock") || pill.kind === "voice" || pill.flashing || pill.crabOn || pill.persistentIndicator

    IdleMonitor {
        enabled: !IslandBus.locked
        timeout: pill.crabIdleSec
        respectInhibitors: true
        onIsIdleChanged: pill.userIdle = isIdle
    }

    TextMetrics {
        id: clockEm
        font.family: "SF Pro Text"
        font.features: { "tnum": 1 }
        font.pixelSize: 13
        font.weight: Font.DemiBold
        text: "00:00"
    }

    TextMetrics {
        id: textEm
        font.family: "SF Pro Text"
        font.features: { "tnum": 1 }
        font.pixelSize: 13
        font.weight: Font.DemiBold
        text: pill.flashText
    }

    TextMetrics {
        id: pctEm
        font.family: "SF Pro Text"
        font.features: { "tnum": 1 }
        font.pixelSize: 12
        font.weight: Font.DemiBold
        text: "100%"
    }

    readonly property bool keysFlash: pill.flashKind === "keys"
    readonly property var langs: ({
        EN: { flag: "🇺🇸", name: "English" },
        US: { flag: "🇺🇸", name: "English" },
        RU: { flag: "🇷🇺", name: "Русский" },
        UA: { flag: "🇺🇦", name: "Українська" },
        DE: { flag: "🇩🇪", name: "Deutsch" },
        FR: { flag: "🇫🇷", name: "Français" },
        PL: { flag: "🇵🇱", name: "Polski" }
    })
    readonly property var lang: pill.langs[pill.flashText]
        || { flag: "", name: pill.flashText }

    TextMetrics {
        id: langEm
        font.family: "SF Pro Text"
        font.features: { "tnum": 1 }
        font.pixelSize: 12
        font.weight: Font.Bold
        font.letterSpacing: 1.2
        text: "WW"
    }

    readonly property var keyCodes: Keyboard.codes.length > 0 ? Keyboard.codes
                                                              : [pill.flashText]
    readonly property int keyGap: 14
    readonly property real keysW:
        pill.keyCodes.length * langEm.width + (pill.keyCodes.length - 1) * pill.keyGap + 4

    readonly property int meterW: Feedback.channel === "source" ? 58 : 0
    readonly property bool hasMeter: pill.osdFlash && pill.flashFraction >= 0

    readonly property real capText: 300
    readonly property real textW: Math.min(textEm.width + 2, pill.capText)

    readonly property var deskList:
        Hyprland.workspaces ? Hyprland.workspaces.values : []
    readonly property int deskCount: pill.deskList.length
    readonly property int dotW: 6
    readonly property int dotGap: 12
    readonly property real desksW: pill.deskCount > 0
        ? pill.deskCount * pill.dotW + (pill.deskCount - 1) * pill.dotGap
        : 0

    readonly property int deskIndex: {
        const f = Hyprland.focusedWorkspace;
        if (!f)
            return 0;
        for (let i = 0; i < pill.deskList.length; i++) {
            if (pill.deskList[i] && pill.deskList[i].id === f.id)
                return i;
        }
        return 0;
    }

    readonly property real markW: pill.inner

    TextMetrics {
        id: deskEm
        font.family: "SF Pro Text"
        font.features: { "tnum": 1 }
        font.pixelSize: 13
        font.weight: Font.Bold
        text: pill.deskFlash ? pill.flashText : ""
    }
    readonly property real deskNumW: 0

    readonly property int split: 22
    readonly property real pctW: pctEm.width * 1.06

    readonly property bool pctOnly:
        pill.osdFlash && pill.flashFraction >= 0
        && pill.flashText === Feedback.percent(pill.flashFraction)

    readonly property bool hasStack: pill.flashing && pill.stacked > 0
    readonly property real stackW:
        pill.hasStack ? Math.round(pill.inner * 0.86) : 0

    // YEMI-Shell: net strip: no internet / sign-in stays on the resting island until fixed
    readonly property bool netHeld: QsSvcBt.NetEvents.holding && !QsSvcBt.BarSpeech.quiet("net") && pill.flashKind === "" && (pill.kind === "clock" || pill.kind === "")
    readonly property real netW: NotchWifiJs.stripWidth(QsSvcBt.NetEvents.last, QsSvcBt.StatsHistory.today.rx + QsSvcBt.StatsHistory.today.tx)
    readonly property real eventW: {
        if (pill.netHeld)
            return pill.netW - 24;
        if (!pill.flashing)
            return 0;
        if (pill.flashKind === "net")
            return pill.netW - 24;
        if (pill.osdFlash) // YEMI-Shell: pill step strip: the strip's width
            return 196;
        if (pill.flashKind === "bt") // YEMI-Shell: bt strip: the device strip's width
            return NotchBtJs.stripWidth(QsSvcBt.BtEvents.last) - 24;
        if (pill.flashKind === "power") // YEMI-Shell: power strip room
            return 172;
        let w;
        if (pill.deskFlash) {
            w = pill.desksW + 20 + pill.deskNumW;
        } else {
            w = pill.keysFlash ? 0 : pill.markW + pill.split;
            if (pill.keysFlash)
                w += pill.keysW;
            else if (!pill.pctOnly)
                w += pill.textW;
            if (pill.hasMeter)
                w += (pill.pctOnly ? 0 : 10) + pill.meterW + 10 + pill.pctW;
        }
        if (pill.hasStack)
            w += 8 + pill.stackW;
        return w;
    }

    readonly property int sideRoom:
        pill.miniMedia && !pill.musicShown ? Math.round(pill.inner + 8) : 0

    readonly property bool persistentIndicator:!pill.flashing && !pill.miniMedia && pill.kind!=="voice" && ["timer","alarm","record","print","task","download","launch","media","shot","clip","fail","done"].includes(pill.kind)
    readonly property string persistentLabel: {
        if(pill.kind==="record" && Native.CaptureState.recording)return Native.CaptureState.recordTime;
        if(pill.kind!=="timer" || !Timers.soonest)return "";
        const seconds=Math.max(0,Math.ceil(Timers.left(Timers.soonest)));
        return Math.floor(seconds/60)+":"+String(seconds%60).padStart(2,"0");
    }
    TextMetrics{id:persistentEm;font.family:"SF Pro Text";font.pixelSize:13;font.weight:Font.DemiBold;text:pill.persistentLabel}
    readonly property real coreW:Math.max(pill.faceUp ? pill.faceRoom : pill.recordShown ? recordFace.implicitWidth : pill.progressShown ? progressFace.implicitWidth : pill.waitingShown ? waitingFace.implicitWidth : pill.dndShown ? dndFace.implicitWidth : pill.awakeShown ? awakeFace.implicitWidth : pill.micCamShown ? micCamFace.implicitWidth : pill.hotShown ? heatFace.implicitWidth : (pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth : pill.meetingShown ? meetingFace.implicitWidth : pill.pomoShown ? pomodoroFace.implicitWidth : pill.stopwatchShown ? stopwatchFace.implicitWidth : pill.timerShown ? timerFace.implicitWidth : pill.musicShown ? musicFace.implicitWidth : pill.restShown ? restFace.implicitWidth : pill.hideClock && !IslandConfig.s("reserveClockSpace") ? 0:clockEm.width,pill.eventW,pill.persistentIndicator ? pill.inner+(pill.persistentLabel ? 9+persistentEm.width:0):0)+(pill.recDot ? 28 : 0)


    implicitWidth: pill.newEvent ? eventSurface.preferredCompactWidth:pill.kind === "voice" ? voice.implicitWidth + 12 : pill.coreW + pill.sideRoom * 2 + (pill.compactMedia ? 14 : 24)
    VoiceView { id:voice; anchors.centerIn:parent; visible:pill.kind === "voice"; keepWave:pill.kind === "voice" && !!pill.Window.window?.visible; width:Math.max(24,pill.width-Math.max(0,pill.height-20)); height:Math.min(implicitHeight,pill.height) }

    readonly property real textRoom: {
        if (pill.maxWidth <= 0)
            return pill.textW;
        let room = pill.maxWidth - 24 - pill.sideRoom * 2 - pill.markW - pill.split;
        if (pill.hasMeter && !pill.pctOnly)
            room -= 10 + pill.meterW + 10 + pill.pctW;
        if (pill.hasStack)
            room -= 8 + pill.stackW;
        return Math.max(16, Math.min(pill.textW, room));
    }

    Row {
        anchors.centerIn:parent;spacing:9
        visible:!pill.newEvent && pill.persistentIndicator && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown
        ShelfIcon{anchors.verticalCenter:parent.verticalCenter;size:Math.min(16,pill.inner);color:pill.tint;icon:"notch/"+({timer:"clock",alarm:"bell",record:"video",print:"file-text",task:"check-circle",download:"download",launch:"external-link",media:"music",shot:"camera",clip:"clipboard",fail:"x",done:"check"}[pill.kind] || "bell")+".svg"}
        Text{visible:!!pill.persistentLabel;text:pill.persistentLabel;color:pill.tint;font.family:"SF Pro Text";font.pixelSize:13;font.weight:Font.DemiBold;font.features:({tnum:1})}
    }
    SequentialAnimation {
        id: pop
        NumberAnimation {
            target: mark; property: "scale"
            to: 1.2; duration: 110
            easing.type: Easing.OutBack; easing.overshoot: 2.4
        }
        NumberAnimation {
            target: mark; property: "scale"
            to: 1.0; duration: 240
            easing.type: Easing.OutCubic
        }
    }

    onFlashTextChanged: if (pill.flashing && !pill.osdFlash) pop.restart()
    onFlashKindChanged: {
        if (pill.notifFlash)
            sweep.restart();
    }

    Item {
        visible:!pill.newEvent
        anchors.fill: parent

        Rectangle {
            id: sweep

            readonly property real span: Math.max(60, pill.maxWidth * 0.55)

            width: sweep.span
            height: pill.height
            anchors.verticalCenter: parent.verticalCenter
            opacity: 0
            visible: opacity > 0.01

            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "transparent" }
                GradientStop { position: 0.5; color: Colors.alpha(pill.tint, 0.3) }
                GradientStop { position: 1.0; color: "transparent" }
            }

            function restart() { run.restart(); }

            SequentialAnimation {
                id: run
                ParallelAnimation {
                    NumberAnimation {
                        target: sweep; property: "x"
                        from: -(pill.maxWidth - pill.width) / 2 - sweep.span
                        to: (pill.maxWidth + pill.width) / 2
                        duration: 620
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Motion.isleContent
                    }
                    SequentialAnimation {
                        NumberAnimation {
                            target: sweep; property: "opacity"
                            to: 1; duration: 160
                        }
                        PauseAnimation { duration: 180 }
                        NumberAnimation {
                            target: sweep; property: "opacity"
                            to: 0; duration: 280
                        }
                    }
                }
            }
        }

        Item {   // YEMI-Shell: net strip: the Wi-Fi strip, revealed as the island widens
            anchors.fill: parent
            clip: true
            visible: netStrip.opacity > 0.01
            NotchWifi.NetStrip {
                id: netStrip
                anchors.centerIn: parent
                width: pill.netW - 22; height: parent.height
                active: pill.flashKind === "net" || pill.netHeld
                opacity: active && pill.width > 160 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        Item {   // YEMI-Shell: bt strip: the device strip, revealed as the island widens
            anchors.fill: parent
            clip: true
            visible: btStrip.opacity > 0.01
            NotchBt.BtStrip {
                id: btStrip
                anchors.centerIn: parent
                width: NotchBtJs.stripWidth(QsSvcBt.BtEvents.last) - 22; height: parent.height
                active: pill.flashKind === "bt"
                opacity: active && pill.width > 160 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        Item {   // YEMI-Shell: power strip: the split notch, revealed as the island widens
            anchors.fill: parent
            clip: true
            visible: powerStrip.opacity > 0.01
            NotchPower.PowerStrip {
                id: powerStrip
                anchors.centerIn: parent
                width: 174; height: parent.height
                active: pill.flashKind === "power"
                opacity: active && pill.width > 110 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        Item {   // YEMI-Shell: osd smooth: the island reveals the strip as it widens
            anchors.fill: parent
            clip: true
            visible: steps.opacity > 0.01
            NotchOsd.StepStrip {
                id: steps
                objectName: "islandPillSteps"
                anchors.centerIn: parent
                width: 198; height: parent.height
                opacity: pill.osdFlash && pill.width > 150 ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
            }
        }

        NotchBot.ClosedBot {   // YEMI-Shell: face; YEMI-Shell: bot
            id: islandFace
            objectName: "islandFace"
            anchors.centerIn: parent
            width: pill.fixedSize ? pill.fixedSize.w : pill.width; height: pill.height
            notch: !!pill.fixedSize && pill.fixedSize.top > 0
            music: pill.songToo
            mood: facePlayer.mood
            moving: Native.ShellMotion.motionScale > 0 && !pill.userIdle && !Stage.gaming && !!pill.Window.window?.visible
            opacity: pill.faceUp ? 1 : 0
            visible: opacity > 0.01 && middle.visible
            Behavior on opacity { NumberAnimation { duration: pill.faceUp ? 220 : 140 } }
        }
        Item {
            id: middle
            scale: pill.fixedSize && !pill.message ? NotchSize.fit(pill.fixedSize, pill.coreW) : 1 // YEMI-Shell: size
            opacity: pill.faceUp ? 0 : 1 // YEMI-Shell: face
            Behavior on opacity { NumberAnimation { duration: pill.faceUp ? 140 : 220 } }
            visible:pill.kind !== "voice" && !pill.osdFlash && steps.opacity < 0.02 && pill.flashKind !== "power" && pill.flashKind !== "low" && powerStrip.opacity < 0.02 && pill.flashKind !== "bt" && btStrip.opacity < 0.02 && pill.flashKind !== "net" && !pill.netHeld && netStrip.opacity < 0.02 // YEMI-Shell: osd close clean
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            width: pill.coreW
            height: pill.height

            Behavior on width {
                NumberAnimation {
                    duration: Motion.isleContentMs
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Motion.isleContent
                }
            }

            Rectangle {
                id: recDot
                objectName: "recDot"
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 8; height: 8; radius: 4; color: "#ff5c5c"
                property bool lit: true
                Timer { interval: 700; repeat: true; running: pill.recDot; onTriggered: recDot.lit = !recDot.lit }
                opacity: !pill.recDot ? 0 : recDot.lit ? 1 : 0.45
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 260 } }
            }
            NotchRest.RecordFace {
                id: recordFace
                objectName: "recordFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.recordShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestRecord
                beside: pill.songToo
                secs: Recorder.elapsed
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.recordShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Component.onCompleted: Recorder.stopHit = recordFace.hitsStop
            }
            NotchRest.MicCamFace {
                id: micCamFace
                objectName: "micCamFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.micCamShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestMicCam
                cam: Native.MicCam.info.cam
                mic: Native.MicCam.info.mic
                app: Native.MicCam.info.app
                more: Native.MicCam.info.more
                muted: QsSvcBt.Audio.micMuted
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.micCamShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Component.onCompleted: Native.MicCam.muteHit = p => pill.micCamShown && !pill.faceUp && micCamFace.hitsMute(p)
            }
            NotchRest.ProgressFace {
                id: progressFace
                objectName: "progressFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.progressShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestProgress
                job: Native.Progress.job
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.progressShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.WaitingFace {
                id: waitingFace
                objectName: "waitingFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.waitingShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestWaiting
                items: Native.Waiting.items
                accent: QsSingletons.Theme.vermLit
                base: QsSingletons.IslandTint.pop
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.waitingShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.AwakeFace {
                id: awakeFace
                objectName: "awakeFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.awakeShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestAwake
                left_ms: Native.KeepAwake.restLeft
                total: Native.KeepAwake.restTotal
                end: Native.KeepAwake.restEnd
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.awakeShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.DndFace {
                id: dndFace
                objectName: "dndFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: visible || pill.dndShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestDnd
                held: Dnd.held
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.dndShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.HeatFace {
                id: heatFace
                objectName: "heatFace"
                anchors.centerIn: parent
                h: visible || pill.hotShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestHot
                temp: QsSvcBt.Heat.temp
                rpm: QsSvcBt.Heat.rpm
                fanMax: QsSvcBt.Heat.fanMax
                hasFan: QsSvcBt.Heat.hasFan
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.hotShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.ChargeFace {
                id: chargeFace
                objectName: "chargeFace"
                anchors.centerIn: parent
                h: visible || pill.chargeShown || pill.lowShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: pill.lowShown ? QsSingletons.Flags.islandRestLow : QsSingletons.Flags.islandRestCharge
                mode: pill.lowShown ? "low" : "charge"
                secsToEmpty: RestUP.UPower.displayDevice ? RestUP.UPower.displayDevice.timeToEmpty : 0
                pct: RestUP.UPower.displayDevice ? Math.round(RestUP.UPower.displayDevice.percentage * 100) : 0
                full: NotchRestJs.isFull(pct, !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.state === RestUP.UPowerDeviceState.FullyCharged)
                secsToFull: RestUP.UPower.displayDevice ? RestUP.UPower.displayDevice.timeToFull : 0
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.chargeShown || pill.lowShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.MeetingFace {
                id: meetingFace
                objectName: "meetingFace"
                anchors.centerIn: parent
                h: visible || pill.meetingShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestMeeting
                title: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.title : ""
                link: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.link : ""
                startMs: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.startMs : 0
                progress: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.progress : 0
                nowMs: QsSvcBt.Reminders.now
                opacity: pill.meetingShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.PomodoroFace {
                id: pomodoroFace
                objectName: "pomodoroFace"
                anchors.centerIn: parent
                h: visible || pill.pomoShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestPomodoro
                phase: Native.PomodoroState.t.currentPhase
                secs: Native.PomodoroState.t.remainingSeconds
                phaseSecs: Native.PomodoroState.t.phaseTime
                done: Native.PomodoroState.t.completedCycles
                rounds: Native.PomodoroState.t.cyclesBeforeLongBreak
                running: !Native.PomodoroState.t.pomodoroPaused
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.pomoShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.StopwatchFace {
                id: stopwatchFace
                objectName: "stopwatchFace"
                anchors.centerIn: parent
                h: visible || pill.stopwatchShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestStopwatch
                secs: pill.stopwatchShown ? Timers.left(Timers.soonest) : 0
                running: !!Timers.soonest && Timers.soonest.running
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.stopwatchShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.TimerFace {
                id: timerFace
                objectName: "timerFace"
                anchors.centerIn: parent
                h: visible || pill.timerShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestTimer
                secsLeft: Timers.soonest ? Timers.left(Timers.soonest) : 0
                level: Timers.soonest ? Timers.progress(Timers.soonest) : 0
                name: Timers.soonest ? NotchRestJs.timerName(Timers.soonest.label) : "Timer"
                running: !!Timers.soonest && Timers.soonest.running
                urgentOn: QsSingletons.Flags.islandRestTimerUrgent
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.timerShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.MusicFace {
                id: musicFace
                objectName: "musicFace"
                anchors.centerIn: parent
                h: visible || pill.musicShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestMusic
                art: Native.MprisState.artUrl || Media.art   // the full-size cover when there is one
                songTitle: Media.title
                artist: Media.artist
                playing: Media.playing
                progress: Media.progress
                tint: pill.mediaTint
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                opacity: pill.musicShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.RestFace {
                id: restFace
                objectName: "restFace"
                anchors.centerIn: parent
                h: visible || pill.restShown ? pill.height : 38 // YEMI-Shell: hidden faces
                look: QsSingletons.Flags.islandRestClock
                now: tick.date
                showTime: QsSingletons.Flags.islandShowsTime
                hasBattery: !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
                pct: RestUP.UPower.displayDevice ? Math.round(RestUP.UPower.displayDevice.percentage * 100) : 0
                charging: !RestUP.UPower.onBattery
                showBattery: QsSingletons.Flags.islandRestBattery
                smart: QsSingletons.Flags.islandRestSmartBattery
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                opacity: pill.restShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            RollText {
                id: clockText
                anchors.horizontalCenter: parent.horizontalCenter
                y: pill.flashing ? -height : pill.crabOn ? parent.height : Math.round((parent.height - height) / 2)
                text: I18n.date(tick.date, "HH:mm")
                color: Colors.fg
                family: Fonts.mono
                pixelSize: 13
                weight: Font.DemiBold
                opacity: pill.hideClock || pill.restShown ? 0 : 1
                scale: pill.hideClock ? 0.86 : 1

                layer.enabled: IslandConfig.s("blurSwap") && opacity < 0.99 && opacity > 0.01
                layer.smooth: true
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blurMax: 16
                    blur: Math.min(1, (1 - clockText.opacity) * 1.4)
                }

                Behavior on y {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.hideClock ? 0 : Motion.isleRevealDelay
                        }
                        NumberAnimation {
                            duration: pill.hideClock ? Motion.isleHideMs
                                                    : Motion.isleRevealMs
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Motion.isleContent
                        }
                    }
                }
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.hideClock ? 0 : Motion.isleRevealDelay
                        }
                        NumberAnimation {
                            duration: pill.hideClock ? Motion.isleHideMs
                                                    : Motion.isleRevealMs
                        }
                    }
                }
                Behavior on scale {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.hideClock ? 0 : Motion.isleRevealDelay
                        }
                        NumberAnimation {
                            duration: pill.hideClock ? Motion.isleHideMs
                                                    : Motion.isleRevealMs
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Motion.isleContent
                        }
                    }
                }
            }

            IslandCrab {
                id: crab
                anchors.horizontalCenter: parent.horizontalCenter
                p: Math.max(2, Math.floor(pill.inner / 9))
                y: Math.round((parent.height - height) / 2) + (pill.crabOn ? 0 : -6)
                body: Colors.accent
                eye: Colors.bg
                opacity: pill.crabOn ? 1 : 0
                visible: opacity > 0.01
                running: pill.crabOn && opacity > 0.99
                dancing: pill.miniMedia

                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation { duration: pill.crabOn ? Motion.isleRevealDelay + 120 : 0 }
                        NumberAnimation { duration: pill.crabOn ? 420 : 140; easing.type: Easing.OutCubic }
                    }
                }
                Behavior on y {
                    SequentialAnimation {
                        PauseAnimation { duration: pill.crabOn ? Motion.isleRevealDelay + 120 : 0 }
                        NumberAnimation { duration: pill.crabOn ? 420 : 140; easing.type: Easing.OutBack }
                    }
                }
            }

            Item {
                id: eventRow
                anchors.horizontalCenter: parent.horizontalCenter
                width: pill.maxWidth > 0
                    ? Math.min(pill.eventW,
                               Math.max(0, pill.maxWidth - 24 - pill.sideRoom * 2))
                    : pill.eventW
                height: pill.inner
                y: pill.flashing ? Math.round((parent.height - height) / 2)
                                 : parent.height
                opacity: pill.flashing ? 1 : 0
                scale: pill.flashing ? 1 : 0.86

                layer.enabled: IslandConfig.s("blurSwap") && opacity < 0.99
                layer.smooth: true
                layer.effect: MultiEffect {
                    blurEnabled: true
                    blurMax: 16
                    blur: Math.min(1, (1 - eventRow.opacity) * 1.4)
                }

                Behavior on y {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.flashing ? Motion.isleRevealDelay : 0
                        }
                        NumberAnimation {
                            duration: pill.flashing ? Motion.isleRevealMs
                                                    : Motion.isleHideMs
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Motion.isleContent
                        }
                    }
                }
                Behavior on opacity {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.flashing ? Motion.isleRevealDelay : 0
                        }
                        NumberAnimation {
                            duration: pill.flashing ? Motion.isleRevealMs
                                                    : Motion.isleHideMs
                        }
                    }
                }
                Behavior on scale {
                    SequentialAnimation {
                        PauseAnimation {
                            duration: pill.flashing ? Motion.isleRevealDelay : 0
                        }
                        NumberAnimation {
                            duration: pill.flashing ? Motion.isleRevealMs
                                                    : Motion.isleHideMs
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Motion.isleContent
                        }
                    }
                }

                Item {
                    id: mark
                    opacity: pill.markVeil
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !pill.deskFlash && !pill.keysFlash
                    width: visible ? pill.markW : 0
                    height: pill.inner

                    Rectangle {
                        anchors.fill: parent
                        visible: pill.notifFlash
                        radius: Math.round(height * 0.34)
                        antialiasing: true
                        color: pillIcon.visible ? "transparent" : Colors.alpha(pill.tint, 0.22)

                        IconImage {
                            id: pillIcon
                            anchors.fill: parent
                            source: pill.notifIconUrl
                            visible: pill.notifIconUrl !== "" && status === Image.Ready
                            asynchronous: true
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !pillIcon.visible
                            text: NotifHistory.appLetter(pill.notifApp)
                            color: pill.tint
                            font.family: "SF Pro Text"
                            font.features: { "tnum": 1 }
                            font.pixelSize: Math.max(9, Math.round(parent.height * 0.52))
                            font.weight: Font.Bold
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: pill.keysFlash
                        radius: Math.round(height * 0.3)
                        antialiasing: true
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Colors.alpha(pill.tint, 0.34) }
                            GradientStop { position: 1.0; color: Colors.alpha(pill.tint, 0.16) }
                        }
                        border.width: 1
                        border.color: Colors.alpha(pill.tint, 0.4)
                    }

                    ClippingRectangle {
                        anchors.fill: parent
                        visible: pill.thumbFlash
                        radius: Math.round(height * 0.3)
                        color: Colors.alpha(pill.tint, 0.22)

                        Image {
                            anchors.fill: parent
                            source: pill.thumbFlash ? pill.clipImage : ""
                            sourceSize.width: 64
                            sourceSize.height: 64
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: false
                        }
                    }

                    ShelfIcon {
                        anchors.centerIn: parent
                        visible: !pill.notifFlash && !pill.osdFlash && !pill.thumbFlash
                        icon: "notch/"+({timer:"clock",alarm:"bell",record:"video",bt:"bluetooth",btoff:"bluetooth",peri:"battery",power:"battery-charging",low:"battery",net:"wifi",vpn:"shield",print:"file-text",clip:"clipboard",keys:"command",desk:"monitor",route:"headphones",focus:"moon",cmd:"terminal",cmdfail:"alert-triangle",task:"check-circle",taskfail:"alert-triangle",shot:"camera",fail:"x",done:"check",gta:"target",rain:"cloud-rain",snow:"cloud-snow",call:"phone",launch:"external-link",download:"download",remind:"bell",sys:"cpu",weather:"cloud"}[pill.flashKind] || "bell")+".svg"
                        color:pill.tint
                        size:Math.min(16,pill.inner)
                    }
                }

                Item {
                    id: desks

                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.deskFlash
                    width: visible ? pill.desksW + 16 + pill.deskNumW : 0
                    height: pill.inner

                    readonly property real slot: pill.dotW + pill.dotGap
                    readonly property real seat:
                        pill.deskIndex * desks.slot + pill.dotW / 2

                    MorphSpring {
                        id: lead
                        springBack: true
                        response: 0.28
                        damping: 0.82
                        epsilon: 0.05
                        target: desks.seat
                    }

                    MorphSpring {
                        id: trail
                        springBack: true
                        response: 0.46
                        damping: 0.84
                        epsilon: 0.05
                        target: desks.seat
                    }

                    readonly property real capH: 8
                    readonly property real capR: 9

                    readonly property real edgeL:
                        Math.min(lead.value, trail.value) - desks.capR
                    readonly property real edgeR:
                        Math.max(lead.value, trail.value) + desks.capR
                    readonly property real stretch:
                        Math.max(0, (desks.edgeR - desks.edgeL) - desks.capR * 2)

                    Row {
                        id: dots
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: pill.dotGap

                        Repeater {
                            model: Hyprland.workspaces

                            Rectangle {
                                required property var modelData
                                required property int index

                                readonly property real cx:
                                    index * desks.slot + pill.dotW / 2
                                readonly property real side:
                                    cx < (desks.edgeL + desks.edgeR) / 2 ? -1 : 1
                                readonly property real near: Math.max(0,
                                    side < 0 ? desks.edgeL - cx : cx - desks.edgeR)
                                readonly property real touch: Math.exp(-near / 8)

                                anchors.verticalCenter: parent.verticalCenter
                                width: pill.dotW
                                height: pill.dotW
                                radius: height / 2
                                antialiasing: true
                                transform: Translate {
                                    x: side * 3.2 * touch * desks.motion
                                }
                                scale: 1 + 0.25 * touch * desks.motion
                                color: Colors.alpha(Colors.fgDim,
                                    0.3 + 0.35 * touch * desks.motion)
                            }
                        }
                    }

                    readonly property real motion:
                        Math.min(1, desks.stretch / 14)

                    property real ghostX: desks.seat
                    property int ghostDir: 0
                    property int lastIndex: pill.deskIndex

                    Connections {
                        target: pill
                        function onDeskIndexChanged() {
                            if (!pill.deskFlash) {
                                desks.lastIndex = pill.deskIndex;
                                return;
                            }
                            desks.ghostDir = pill.deskIndex > desks.lastIndex ? 1 : -1;
                            desks.ghostX = desks.lastIndex * desks.slot + pill.dotW / 2;
                            desks.lastIndex = pill.deskIndex;
                            ghostRun.restart();
                            ringLater.restart();
                        }
                    }

                    Rectangle {
                        id: ghost
                        property real t: 1
                        x: 8 + desks.ghostX - width / 2 + desks.ghostDir * 16 * ghost.t
                        anchors.verticalCenter: parent.verticalCenter
                        width: desks.capR * 2 * (1 + 0.9 * ghost.t)
                        height: desks.capH * (1 - 0.35 * ghost.t)
                        radius: height / 2
                        antialiasing: true
                        visible: ghost.t < 1
                        opacity: 0.55 * (1 - ghost.t)
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Colors.alpha(pill.tint, desks.ghostDir > 0 ? 0.0 : 1) }
                            GradientStop { position: 1.0; color: Colors.alpha(pill.tint, desks.ghostDir > 0 ? 1 : 0.0) }
                        }
                        NumberAnimation {
                            id: ghostRun
                            target: ghost; property: "t"
                            from: 0; to: 1; duration: 700
                            easing.type: Easing.OutCubic
                        }
                    }

                    Timer { id: ringLater; interval: 240; onTriggered: ringRun.restart() }
                    Rectangle {
                        id: ring
                        property real t: 1
                        anchors.verticalCenter: parent.verticalCenter
                        x: 8 + desks.seat - width / 2
                        width: desks.capR * 2 + 14 * ring.t
                        height: desks.capH + 10 * ring.t
                        radius: height / 2
                        antialiasing: true
                        color: "transparent"
                        border.width: 1.2
                        border.color: Colors.alpha(Qt.lighter(pill.tint, 1.2), 0.6 * (1 - ring.t))
                        visible: ring.t < 1
                        NumberAnimation {
                            id: ringRun
                            target: ring; property: "t"
                            from: 0; to: 1; duration: 620
                            easing.type: Easing.OutCubic
                        }
                    }

                    Rectangle {
                        x: marker.x - 3
                        y: marker.y - 3
                        width: marker.width + 6
                        height: marker.height + 6
                        radius: height / 2
                        antialiasing: true
                        color: Colors.alpha(pill.tint, 0.18)
                    }

                    Rectangle {
                        id: marker

                        x: 8 + desks.edgeL
                        width: desks.edgeR - desks.edgeL
                        height: desks.capH
                        radius: height / 2
                        antialiasing: true
                        anchors.verticalCenter: parent.verticalCenter

                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: Colors.alpha(pill.tint, 0.82) }
                            GradientStop { position: 1.0; color: pill.tint }
                        }
                    }
                }

                Row {
                    id: tailRow
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    visible: !pill.deskFlash

                    readonly property color ink: {
                        switch (pill.flashKind) {
                        case "power":
                        case "peri":
                        case "bt":
                        case "vpn":
                        case "keys":
                        case "fail":
                        case "done":
                        case "cmd":
                            return Qt.lighter(pill.tint, 1.08);
                        case "osd":
                            if (Feedback.flat)
                                return Colors.warn;
                        }
                        return Colors.fg;
                    }

                Item {
                    id: langCard
                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.keysFlash
                    width: visible ? pill.keysW : 0
                    height: pill.inner

                    readonly property int at: Math.max(0, pill.keyCodes.indexOf(pill.flashText))
                    readonly property real slot: langEm.width + pill.keyGap

                    MorphSpring {
                        id: dotX
                        springBack: true
                        response: 0.42
                        damping: 0.9
                        epsilon: 0.05
                        target: langCard.at * langCard.slot + langEm.width / 2
                        Component.onCompleted: dotX.land()
                    }

                    Row {
                        id: codeRow
                        x: 2
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.verticalCenterOffset: -2
                        spacing: pill.keyGap

                        Repeater {
                            model: pill.keyCodes

                            Text {
                                id: code
                                required property string modelData
                                required property int index
                                readonly property bool on: index === langCard.at

                                width: langEm.width
                                horizontalAlignment: Text.AlignHCenter
                                text: modelData
                                color: code.on ? "white" : Colors.alpha(Colors.fg, 0.32)
                                scale: code.on ? 1.08 : 0.94
                                font.family: "SF Pro Text"
                                font.features: { "tnum": 1 }
                                font.pixelSize: 12
                                font.weight: Font.Bold
                                font.letterSpacing: 1.2

                                Behavior on color { ColorAnimation { duration: 420; easing.type: Easing.InOutCubic } }
                                Behavior on scale { NumberAnimation { duration: 420; easing.type: Easing.OutCubic } }

                                property real haze: code.on ? 0 : 0.55
                                Behavior on haze { NumberAnimation { duration: 460; easing.type: Easing.InOutCubic } }
                                layer.enabled: pill.keysFlash
                                layer.effect: MultiEffect {
                                    blurEnabled: true
                                    blurMax: 10
                                    blur: code.haze
                                }
                            }
                        }
                    }

                    Rectangle {
                        readonly property real stretch: Math.min(10, Math.abs(dotX.velocity) * 0.05)
                        width: 4 + stretch
                        height: 4
                        radius: 2
                        antialiasing: true
                        x: codeRow.x + dotX.value - width / 2
                        y: codeRow.y + codeRow.height + 1
                        color: Qt.lighter(pill.tint, 1.15)
                    }
                }

                Marquee {
                    id: label
                    anchors.verticalCenter: parent.verticalCenter
                    visible: !pill.deskFlash && !pill.pctOnly
                             && pill.flashKind !== "keys" && text !== ""
                    width: visible ? pill.textRoom : 0
                    height: pill.inner
                    text: pill.flashText
                    color: tailRow.ink
                    align: pill.notifFlash || pill.flashKind === "call"
                           ? Text.AlignLeft : Text.AlignRight
                    family: Fonts.display
                    pixelSize: 13
                    weight: Font.DemiBold
                    speed: 38
                    hold: 900
                    fade: 14
                    gap: 34
                    running: pill.flashing

                    Behavior on width {
                        NumberAnimation {
                            duration: Motion.isleContentMs
                            easing.type: Easing.Bezier
                            easing.bezierCurve: Motion.isleContent
                        }
                    }
                }

                Item {
                    id: stack

                    anchors.verticalCenter: parent.verticalCenter
                    visible: pill.hasStack
                    width: visible ? pill.stackW : 0
                    height: pill.stackW
                    opacity: pill.hasStack ? 1 : 0
                    scale: pill.hasStack ? 1 : 0.6

                    Behavior on opacity {
                        NumberAnimation { duration: Motion.isleRevealMs }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: Motion.isleRevealMs
                            easing.type: Easing.OutBack
                            easing.overshoot: 1.8
                        }
                    }

                    Rectangle {
                        id: stackDisc
                        anchors.fill: parent
                        radius: height / 2
                        antialiasing: true
                        color: Colors.alpha(Colors.fgDim, 0.20)

                        Text {
                            anchors.centerIn: parent
                            text: I18n.tr("+") + pill.stacked
                            color: Colors.fgDim
                            font.family: "SF Pro Text"
                            font.features: { "tnum": 1 }
                            font.pixelSize: Math.max(8, Math.round(parent.height * 0.5))
                            font.weight: Font.Bold
                        }
                    }

                    SequentialAnimation {
                        id: stackPop
                        NumberAnimation {
                            target: stackDisc; property: "scale"
                            to: 1.28; duration: 120
                            easing.type: Easing.OutBack; easing.overshoot: 2.6
                        }
                        NumberAnimation {
                            target: stackDisc; property: "scale"
                            to: 1.0; duration: 260
                            easing.type: Easing.OutCubic
                        }
                    }

                    Connections {
                        target: pill
                        function onStackedChanged() {
                            if (pill.stacked > 0)
                                stackPop.restart();
                        }
                    }
                }
                }
            }
        }

        Item {
            id: miniArt
            anchors.left: parent.left
            anchors.leftMargin: pill.compactMedia ? 6 : 6
            anchors.verticalCenter: parent.verticalCenter
            width: pill.inner
            height: width
            opacity: pill.miniMedia && !pill.musicShown ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { NumberAnimation { duration:Motion.isleHideMs } }
            ShelfRoundedSurface {
                id: record;objectName:"compact-record-mask";antialiasing:true
                anchors.fill:parent
                opacity:pill.artVeil
                radius:width/2
                color:Colors.alpha(pill.mediaTint,0.28)

                Image {
                    id:miniCoverArt;objectName:"compact-media-art"
                RotationAnimator on rotation {
                    from:0;to:360;duration:14000;loops:Animation.Infinite
                    running:miniArt.visible && pill.miniMedia && !Native.SettingsPreferences.accessibility.reduceMotion
                    paused:running && (!Media.playing || Stage.gaming)
                }
                    anchors.fill:parent
                    visible:Media.art!==""
                    source:Media.art
                    fillMode:Image.PreserveAspectCrop
                    asynchronous:true;cache:true;smooth:true;mipmap:true
                    sourceSize:Qt.size(Math.max(96,Math.ceil(width*Screen.devicePixelRatio*4)),Math.max(96,Math.ceil(height*Screen.devicePixelRatio*4)))
                }
                ShelfIcon {
                    objectName:"compact-media-fallback"
                    anchors.centerIn:parent;visible:miniCoverArt.status!==Image.Ready
                    icon:"notch/music.svg";color:pill.mediaTint
                    size:Math.max(8,parent.width*.6)
                }
                Rectangle {
                    anchors.centerIn:parent;width:3;height:width;radius:width/2
                    color:"#c0000000";border.width:.5;border.color:"#70ffffff"
                }
            }
        }

        IslandBars {
            id: miniBars

            anchors.right: parent.right
            anchors.rightMargin: pill.compactMedia ? 6 : 8
            anchors.verticalCenter: parent.verticalCenter
            width: pill.inner
            height: Math.round(pill.inner * 0.8)
            tint: pill.mediaTint
            live: pill.miniMedia
            opacity: pill.miniMedia && !pill.musicShown ? 1 : 0
            scale: pill.miniMedia ? 1 : 0.5
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: pill.miniMedia ? Motion.isleRevealMs + 80 : Motion.isleHideMs
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Motion.isleContent
                }
            }
            Behavior on scale {
                NumberAnimation {
                    duration: pill.miniMedia ? Motion.isleRevealMs + 80 : Motion.isleHideMs
                    easing.type: Easing.OutBack
                    easing.overshoot: 1.6
                }
            }
        }
    }
}
