// From Quickintosh (GPL-3.0-or-later), RosaIntegration.qml @ assembled; see qi/NOTICE.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter as NativeNotifications
import qs.qi.rosa.overlays as Rosa
import qs.qi.rosa.panels as RosaPanels
import qs.qi.rosa.services as RosaServices
import "yemi/notchosd" as NotchOsd

Scope {
    id: root
    property bool enabled: false
    property bool locked: false
    property real brightness: -1
    readonly property bool osdActive: enabled && !locked && RosaServices.IslandConfig.s("enabled") && RosaServices.IslandConfig.on("osd")
    property bool feedbackReady: false
    Timer { interval: 1500; running: true; onTriggered: root.feedbackReady = true }
    onBrightnessChanged: {
        if (root.feedbackReady && root.osdActive && root.brightness >= 0)
            RosaServices.Feedback.flash("󰃞",root.brightness,true,"Brightness",false,"brightness")
    }
    Binding { target:RosaServices.VoiceCalls; property:"enabled"; value:root.enabled && !root.locked && RosaServices.IslandConfig.s("enabled") && RosaServices.IslandConfig.s("voiceEnabled") }
    signal settingsOpening()
    function openSettings() {
        if(root.locked) return
        closeAuxiliary()
        settingsOpening()
        SettingsLauncher.open("RosaPage")
    }
    onLockedChanged: { if (locked) closeAuxiliary() }
    Connections {
        target: RosaServices.IslandBus
        function onSettingsRequested() { root.openSettings() }
    }
    Binding { target: RosaServices.IslandBus; property: "locked"; value: root.locked }
    // YEMI-Shell: side pill (E): changes made on the island show at the screen edge
    NotchOsd.SidePill { enabled: root.osdActive }
    LazyLoader {
        id: islandLoader
        active: root.enabled && RosaServices.IslandConfig.s("enabled")
        Rosa.Island {}
    }
    function closeAuxiliary(except) {
        for (var loader of [timerPanel])
            if (loader !== except) loader.active = false
    }
    function openPanel(name) {
        // YEMI-Shell: one Stats and Calendar: the owner's cards on the NotchBar dashboard
        if (name === "system" || name === "processes" || name === "calendar") {
            if (root.locked) return false
            ShelfState.yemiViewRequest = ""
            ShelfState.yemiViewRequest = name === "calendar" ? "calendar" : "stats"
            ShelfState.reveal(0)
            return true
        }
        var loader = ({timers:timerPanel})[name]
        if (!loader || root.locked) return false
        closeAuxiliary(loader)
        settingsOpening()
        loader.active = true
        Qt.callLater(function(){if(loader.item) loader.item.shown = true})
        return true
    }
    LazyLoader { id:timerPanel; active:false; RosaPanels.TimerPanel { onShownChanged: { if(!shown) timerPanel.active=false } } }
    Connections {
        target: RosaServices.IslandBus
        function onScreenshotSaved(path){if(islandLoader.item)islandLoader.item.shot(path)}
        function onSysOpen() { root.openPanel("system") }
        function onProcsOpen() { root.openPanel("processes") }
        function onCalendarAt(ms) { root.openPanel("calendar") }
    }
    Process {
        running: root.enabled && !root.locked && !!islandLoader.item && RosaServices.IslandConfig.on("shot")
        command: ["python3",(Quickshell.shellDir + "/qi")+"/rosa/watch-screenshots.py"]
        stdout: SplitParser {
            onRead: line => {
                try { if(islandLoader.item) islandLoader.item.shot(JSON.parse(line)) }
                catch(error) { console.warn("Rosa screenshot event:",error) }
            }
        }
    }
    IpcHandler {
        target: "rosa"
        function settings(): void { root.openSettings() }
        function panel(name:string): string {return root.openPanel(name) ? "opened" : "unavailable"}
        function close(): void { root.closeAuxiliary(); if(islandLoader.item) { islandLoader.item.runDemo("stop"); islandLoader.item.mediaBig=false; islandLoader.item.dismiss() } }
        function status(): string {
            return JSON.stringify({enabled:root.enabled,loaded:!!islandLoader.item,locked:root.locked,
                inBar:RosaServices.IslandConfig.s("inBar"),offsetX:RosaServices.IslandConfig.s("offsetX"),pillHeight:RosaServices.IslandConfig.s("pillHeight"),settingsProvider:"quickintosh",leftActivity:islandLoader.item ? islandLoader.item.leftKind : "",downloads:islandLoader.item ? islandLoader.item.downloading : 0,kind:islandLoader.item ? islandLoader.item.kind : "",flashKind:islandLoader.item ? islandLoader.item.flashKind : "",
                notifications:NativeNotifications.NotifService.trackedCount,popups:NativeNotifications.NotifService.popupModel.count,
                voiceActive:RosaServices.VoiceCalls.active,voiceClient:RosaServices.VoiceCalls.call ? RosaServices.VoiceCalls.call.client : "",voiceParticipants:RosaServices.VoiceCalls.participants.length,voiceSpeaking:RosaServices.VoiceCalls.speakingCount,voiceControls:RosaServices.VoiceCalls.controlsAvailable,voiceImage:!!RosaServices.VoiceCalls.image,voiceError:RosaServices.VoiceCalls.error,expandedScreens:RosaServices.IslandBus.expandedScreens,knobs:Object.keys(RosaServices.IslandConfig.spec).length})
        }
        function set(name:string, value:string): string {
            if (!islandLoader.item) return "island inactive"
            return islandLoader.item.knob(name,value)
        }
    }
}
