// From Quickintosh (GPL-3.0-or-later), rosa/overlays/IslandDashboard.qml @ assembled; see qi/NOTICE.
import qs.qi.startup as Startup
import QtQuick
import qs.qi.rosa.reusables as MediaVisual
import QtQuick.Shapes
import Quickshell.Services.Pipewire
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Widgets
import "../../island-shelf"
import qs.qi.services
import qs.qi.components
// YEMI-Shell: no ui.widgets import (nothing used from it; phase 5 brings widgets)
import qs.qi.rosa.services
import qs.qi.ui.topbar.notch.dashboard
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.ui.widgets.types
import "../../../singletons" as QsSingletons
import "../../yemi/notchhome" as NotchHome
import "../../yemi/notchhome/notchhome.js" as NHJ
import "../../yemi/notchmusic" as NotchMusic
import "../../../services" as QsSvc
import "../../yemi/extensions" as Ext
import "../../yemi/notchweather" as NotchWeather
import "../../yemi/notchnotif" as NotchNotif
import "../../yemi/notchtray" as NotchTray
import "../../yemi/notchsound" as NotchSound
import "../../yemi/notchclip" as NotchClip
import "../../yemi/notchcamera" as NotchCamera
import "../../yemi/notchlive" as NotchLive
import "../../yemi/notchstorage" as NotchStorage
import "../../yemi/notchawake" as NotchAwake
import "../../yemi/notchai" as NotchAi
import "../../yemi/notchcontrols" as NotchControls
import "../../yemi/notchdesign" as NotchDesign

PanelWindow {
    Binding on visible { when: Startup.Gate.pending; value: false }

    id: panel
    readonly property var playerSurface:visible && expandedBody ? ({screen:output.name,screenWidth:output.width,
        x:(output.width-width)/2+body.x,width:body.width,
        bottom:margins.top+Math.max(body.y+body.height,(navigation.visible ? navigation.y+navigation.height:0), (notchNav.visible ? notchNav.y+notchNav.height:0))}) : null
    onPlayerSurfaceChanged:ShelfState.publishPlayerSurface(output.name,playerSurface)
    QtObject{property string ownerScreen:'';Component.onCompleted:ownerScreen=panel.output.name;Component.onDestruction:if(ownerScreen)ShelfState.publishPlayerSurface(ownerScreen,null)}
    required property var output
    screen: output
    anchors.top: true
    margins.top: panel.attachedNotch ? 0:Math.max(0,capsuleTop)
    implicitWidth: Math.min(output.width-32,Math.max(1000,IslandConfig.s("shelfWidth")))
    implicitHeight: Math.min(output.height-Math.max(0,margins.top),Math.max(900,IslandConfig.s("shelfHeight")+180))
    exclusiveZone: -1
    color: 'transparent'
    WlrLayershell.namespace: 'yemi-shell-island-dashboard'
    WlrLayershell.layer: WlrLayer.Overlay
    // YEMI-Shell: Esc closes the open dashboard (backup for a tap outside); it takes the keyboard while open
    WlrLayershell.keyboardFocus: panel.expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
    // YEMI-Shell: NotchBar typing: Esc goes to NotchHome's text box while one is open
    property bool notchTyping: false
    Shortcut { sequences: ["Escape"]; enabled: panel.expanded && !panel.notchTyping; context: Qt.WindowShortcut; onActivated: panel.dismissed() }

    // YEMI-Shell: Inter, the open lookalike of Apple's SF fonts (not bundled)
    QtObject { id: sfText; readonly property string name: "Inter" }
    QtObject { id: sfDisplay; readonly property string name: "Inter Display" }

    function weatherImage(code, daytime) {
        if (!daytime && code <= 1) return "night"
        if (code >= 95) return "storm"
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return "snow"
        if (code === 65 || code === 67 || code === 82) return "heavy-rain"
        if (code >= 51 && code <= 82) return "rain"
        if (code === 2) return "partly"
        if (code >= 3) return "clouds"
        return "sun"
    }
    component WeatherArt: Image {
        required property int code
        property bool daytime: true
        source: Qt.resolvedUrl("assets/weather-" + panel.weatherImage(code, daytime) + ".png")
        sourceSize: Qt.size(128,128)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
    }

    component IslandButton: Button {
        id: control
        implicitHeight: 30
        implicitWidth: Math.max(30, label.implicitWidth + 24)
        property string symbol: ({"‹":"skip-back","›":"skip-forward","Ⅱ":"pause","▶":"play"})[text] || ""
        padding: 8
        background: Rectangle {
            radius: height / 2
            color: control.down ? "#40ffffff" : control.hovered ? "#2bffffff" : "#19ffffff"
            border.color: "#28ffffff"
        }
        contentItem: Text {
            id: label
            text: control.symbol ? "" : control.text
            ShelfIcon { anchors.centerIn: parent; visible:!!control.symbol; size:17; icon: control.symbol; color:control.enabled ? "white":"#77777c" }
            color: control.enabled ? "#f5f5f7" : "#77777c"
            font.family: sfText.name
            font.pixelSize: 12
            font.weight: Font.Medium
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }

    component IslandSwitch: Switch {
        id: control
        implicitHeight: 36
        implicitWidth: caption.implicitWidth + 54

        spacing: 16
        padding: 0
        indicator: Rectangle {
            x: control.width - width
            y: (control.height - height) / 2
            width: 38; height: 23; radius: 12
            color: control.checked ? "#4bce77" : "#4a4a50"
            Rectangle {
                x: control.checked ? 17 : 2
                y: 2; width: 19; height: 19; radius: 10
                color: "white"
                Behavior on x { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
            }
        }
        contentItem: Text {
            id: caption
            text: control.text
            color: "#eeeeef"
            font.family: sfText.name
            font.pixelSize: 13
            verticalAlignment: Text.AlignVCenter
            rightPadding: 48
            elide: Text.ElideRight
        }
    }

    // YEMI-Shell: NotchBar shape follows rosa's notch / island setting (surfaceMode)
    readonly property bool attachedNotch:((output.name===Quickshell.screens[0]?.name ? IslandConfig.s("surfaceMode"):IslandConfig.s("externalSurfaceMode"))==="notch")
    property real capsuleTop: 3
    property real capsuleWidth: 92
    property real capsuleHeight: 26
    property real capsuleCorner: 18 // YEMI-Shell: size
    readonly property real grownCorner: Math.min(body.radius, panel.capsuleCorner + Math.max(0, body.height - panel.capsuleHeight))
    readonly property bool expandedBody: expanded && entered
    property bool expanded: false
    property bool geometryExpanded:false
    readonly property real targetWidth:page===3 ? Math.min(width,panel.musicWidth):QsSingletons.Flags.islandDashboard && page===0 ? Math.min(width,NHJ.viewSize(panel.notchView,panel.notchScale,QsSvc.WidgetStrip.layout.width).width):Math.min(width,page===0 && IslandConfig.s("shelfAdaptiveWidth") ? Math.min(IslandConfig.s("shelfWidth"),Math.max(380,[1,2,3,4].filter(i=>IslandConfig.s("shelfSlot"+i)!=="none").length*380)):pageWidth)
    readonly property bool geometryReady:Math.abs(body.width-targetWidth)<1 && Math.abs(body.height-bodyHeight)<1
    readonly property bool collapsed:!expanded && !geometryExpanded && Math.abs(body.width-Math.min(width,capsuleWidth))<1 && Math.abs(body.height-capsuleHeight)<1
    signal collapseFinished()
    onCollapsedChanged:if(collapsed)collapseFinished()
    Connections{target:body;function onWidthChanged(){panel.queueCollapseHandoff()}function onHeightChanged(){panel.queueCollapseHandoff()}}
    function queueCollapseHandoff(){if(!expanded && collapsed)Qt.callLater(function(){if(panel.collapsed)panel.collapseFinished()})}
    onExpandedChanged:{
        // YEMI-Shell: NotchBar morph: grow only once the window is on screen
        if(expanded){closeGeometry.stop();if(!QsSingletons.Flags.islandDashboard || panel.surfaceFrames>=2)geometryExpanded=true}
        else {closeGeometry.restart()}
    }
    Timer{id:closeGeometry;interval:SettingsPreferences.accessibility.reduceMotion ? 0:80;onTriggered:panel.geometryExpanded=false}
    signal surfacePresented()
    Connections{target:panel;function onSurfacePresented(){if(panel.expanded)panel.geometryExpanded=true}}
    property int surfaceFrames:0
    onVisibleChanged:if(!visible)surfaceFrames=0
    FrameAnimation{running:panel.visible && panel.expanded && panel.surfaceFrames<2;onTriggered:{panel.surfaceFrames++;if(panel.surfaceFrames===2)panel.surfacePresented()}}
    property bool entered: false
    Component.onCompleted: Qt.callLater(() => entered = true)
    signal pointerChanged(bool inside)
    readonly property int pageWidth:({1:800,2:540,3:460,4:800,5:520,6:800,7:800,8:panel.extWidth,9:800,10:800,11:800,12:800,14:800,13:800})[page] || IslandConfig.s("shelfWidth")
    property var hub:null
    property int calendarPreferredHeight:300
    property string detailWidget:"calendar"
    property int page: 0
    readonly property bool editorActive:page===8 && ShelfState.editing && expanded && visible
    onEditorActiveChanged:ShelfState.setEditor(output.name,editorActive)
    Component.onDestruction:ShelfState.setEditor(output.name,false)

    readonly property int audioBodyHeight:Math.min(340,78+Math.max(1,Pipewire.nodes.values.filter(n=>n.isStream && n.audio).length)*46)
    readonly property int detailBodyHeight:Math.min(output.height-120,({calendar:calendarPreferredHeight,calculator:452,keys:440,openrouter:340,aiStats:800,plane:440,stocks:440,sales:380,iconSettings:520,navigation:520,batteries:260,translate:260,ring:430,jobs:320,queue:540,developer:320,vault:360,terminal:320,teleprompter:330,transcribe:300,breather:340})[detailWidget] || IslandConfig.s("shelfHeight"))
    readonly property int bodyHeight: panel.page===3 ? panel.musicHeight:QsSingletons.Flags.islandDashboard && panel.page===0 ? NHJ.viewSize(panel.notchView,panel.notchScale,QsSvc.WidgetStrip.layout.width).height:panel.page===0 ? IslandConfig.s("shelfHeight")+(ShelfState.editing ? 118:28):panel.page===8 ? panel.extHeight:({13:300,14:300,1:300,4:300,5:300,6:300,7:300,9:336,10:300,11:300,12:300})[panel.page] || IslandConfig.s("shelfHeight")
    readonly property var notices: {
        const entries = []
        for (const list of [NotifService.appGroupsList, NotifService.systemGroupsList])
            for (const group of list)
                for (const item of group.items) entries.push(item)
        return entries
    }
    property int pendingPage: 0
    function pageBodyWidth(index){if(index===3)return Math.min(width,panel.musicWidth);if(QsSingletons.Flags.islandDashboard && index===0)return Math.min(width,NHJ.viewSize(panel.notchView,panel.notchScale,QsSvc.WidgetStrip.layout.width).width);return Math.min(width,index===0 && IslandConfig.s("shelfAdaptiveWidth") ? Math.min(IslandConfig.s("shelfWidth"),Math.max(380,[1,2,3,4].filter(i=>IslandConfig.s("shelfSlot"+i)!=="none").length*380)):({1:800,2:540,3:460,4:800,5:520,6:800,7:800,8:panel.extWidth,9:800,10:800,11:800,12:800,14:800,13:800})[index] || IslandConfig.s("shelfWidth"))}
    function pageBodyHeight(index){if(index===3)return panel.musicHeight;if(QsSingletons.Flags.islandDashboard && index===0)return NHJ.viewSize(panel.notchView,panel.notchScale,QsSvc.WidgetStrip.layout.width).height;return index===0 ? IslandConfig.s("shelfHeight")+(ShelfState.editing ? 118:28):index===8 ? panel.extHeight:({13:300,14:300,1:300,4:300,5:300,6:300,7:300,9:336,10:300,11:300,12:300})[index] || IslandConfig.s("shelfHeight")}
    property var visitedPages:({0:true})
    property int prewarmCursor:0
    readonly property var prewarmPages:[2,5,11,13]
    Timer{interval:250;running:panel.prewarmCursor<panel.prewarmPages.length;repeat:true;onTriggered:{const next=Object.assign({},panel.visitedPages);next[panel.prewarmPages[panel.prewarmCursor++]]=true;panel.visitedPages=next}}
    function selectPage(index) {
        if(index<0 || index>14)return;
        if(index===2){notchGo(0,"stats");return} // YEMI-Shell: one Stats
        if(!visitedPages[index]){const next=Object.assign({},visitedPages);next[index]=true;visitedPages=next}
        pendingPage=index;page=index;
    }
    property var selectedHour: null
    readonly property int displayedCode: selectedHour?.code ?? WeatherState.weatherCode
    readonly property bool displayedDay: selectedHour?.isDay ?? WeatherState.isDay
    signal dismissed()
    // Some controls retain hover state until Wayland sends a new enter event.
    // Check the actual pointer only while the panel is open.
    Timer {
        interval: 280
        running: false
        repeat: true
        onTriggered: cursorCheck.running = true
    }
    Process {
        id: cursorCheck
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                const monitor = Hyprland.monitorFor(panel.output)?.lastIpcObject
                if (!monitor || !panel.expanded || ShelfState.holdOpen) return
                let point
                try { point = JSON.parse(text) } catch (_) { return }
                const x = point.x - monitor.x - (panel.output.width - body.width) / 2
                const y = point.y - monitor.y - panel.capsuleTop
                if (x < 0 || x > body.width || y < -8 || y > body.height+66)
                    panel.dismissed()
            }
        }
    }
    // YEMI-Shell: a NotchBar card asked for by yemi/RosaBridge (ipc island open stats / calendar)
    Connections{target:ShelfState;function onYemiViewRequestChanged(){if(ShelfState.yemiViewRequest)panel.notchGo(0,ShelfState.yemiViewRequest)}}
    Connections{target:ShelfState;function onReveal(page){panel.selectPage(page)}}
    DropArea{anchors.fill:parent;keys:['text/uri-list'];onEntered:{panel.pointerChanged(true);panel.selectPage(6)}
    onExited:panel.pointerChanged(false)
    onDropped:drop=>{ShelfState.add(drop.urls);drop.acceptProposedAction()}}


    function condition(code) {
        if (code >= 95) return I18n.tr('Thunderstorm')
        if ((code >= 71 && code <= 77) || code === 85 || code === 86) return I18n.tr('Snow')
        if (code >= 51 && code <= 57) return I18n.tr('Drizzle')
        if (code === 61 || code === 80) return I18n.tr('Light rain')
        if (code === 65 || code === 82) return I18n.tr('Heavy rain')
        if (code >= 61 && code <= 82) return I18n.tr('Rain')
        if (code === 45 || code === 48) return I18n.tr('Fog')
        if (code === 3) return I18n.tr('Cloudy')
        if (code === 2) return I18n.tr('Partly cloudy')
        return I18n.tr('Clear')
    }

    mask: Region { item:ShelfState.menuCount>0 ? panel.contentItem:body; radius:ShelfState.menuCount>0 ? 0:panel.attachedNotch ? 0:52; Region { item: navigation; radius: 18 } Region { item: notchNav; radius: 22 } Region{item:notchWings} }
    // YEMI-Shell: fade wings (the notch's top corners are black with the Fade, like its top edge)
    readonly property bool fadeOn: IslandConfig.s("shelfMaterial")==="dynamic" && RenderingState.glassEnabled && !ShelfState.lowBatteryMaterial
    // YEMI-Shell: solid black
    readonly property bool solidBlack: IslandConfig.s("shelfMaterial")==="black" || ShelfState.lowBatteryMaterial
    Binding { target: QsSingletons.IslandTint; property: "openBlack"; value: panel.solidBlack }
    Shape{id:notchWings;visible:panel.attachedNotch && panel.geometryExpanded;anchors.top:body.top;anchors.horizontalCenter:body.horizontalCenter;width:visible ? body.width+56:0;height:visible ? 28:0;preferredRendererType:Shape.CurveRenderer
        ShapePath{strokeWidth:-1;fillColor:panel.fadeOn || panel.solidBlack ? "#ff000000" : Qt.tint(body.color, QsSingletons.Flags.islandDashboard && (panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3 || panel.page===8 || panel.page===1 || panel.page===13 || panel.page===9 || panel.page===12 || panel.page===14 || panel.page===11 || panel.page===5 || panel.page===7 || panel.page===10 || panel.page===6 || panel.page===4) ? "#0dffffff" : "#00000000") /* YEMI-Shell: notch merge */;startX:0;startY:0
            PathQuad{x:29;y:28;controlX:28;controlY:0}
            PathLine{x:29;y:0}
            PathLine{x:0;y:0}
            PathMove{x:notchWings.width-29;y:0}
            PathLine{x:notchWings.width-29;y:28}
            PathQuad{x:notchWings.width;y:0;controlX:notchWings.width-28;controlY:0}
            PathLine{x:notchWings.width-28;y:0}
        }
    }
    // YEMI-Shell: NotchBar home (docs/ISLAND-DASHBOARD.md)
    // YEMI-Shell: NotchBar views (Home, Stats): the body follows NotchHome's view
    property string notchView: "home"
    // YEMI-Shell: NotchBar size: Settings > Island > Dashboard width scales the whole dashboard
    readonly property real notchScale: NHJ.scaleFor(IslandConfig.s("shelfWidth"))
    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed()
        shown: panel.expanded
        resources: ResourcesState
        onViewChanged: panel.notchView = view
        Connections { target: panel; function onNotchViewRequestChanged() { if (panel.notchViewRequest) view = panel.notchViewRequest } }
        u: panel.notchScale
        onTypingChanged: panel.notchTyping = typing
        // YEMI-Shell: NotchBar weather (rosa's WeatherState)
        weather: WeatherState
        // YEMI-Shell: NotchBar timer (rosa's Timers)
        timers: Timers
        // YEMI-Shell: widget strip: a card opens its rosa page
        onPageRequested: page => panel.selectPage(page)
        onViewRequested: (page, view) => panel.notchGo(page, view) } } // YEMI-Shell: Home Power button
    ShelfRoundedSurface {
        id: body
        smoothTopCorners:!panel.attachedNotch
        antialiasing:true
        MouseArea{anchors.fill:parent;acceptedButtons:Qt.RightButton;onClicked:panel.dismissed()}
        anchors.horizontalCenter: parent.horizontalCenter
        width: panel.geometryExpanded ? panel.targetWidth : Math.min(parent.width, panel.capsuleWidth)
        height: panel.geometryExpanded ? panel.bodyHeight + designRow.extra : panel.capsuleHeight // YEMI-Shell: design edit
        // YEMI-Shell: NotchBar music corners: the YEMI SHELL player's 32 on the Music page
        // YEMI-Shell: widget strip corners
        radius: panel.page===3 ? Math.min(32,height/2)
              : QsSingletons.Flags.islandDashboard && (panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3 || panel.page===8 || panel.page===1 || panel.page===13 || panel.page===9 || panel.page===12 || panel.page===14 || panel.page===11 || panel.page===5 || panel.page===7 || panel.page===10 || panel.page===6 || panel.page===4) ? Math.min(30,height/2)
              : Math.min(52,height/2)
        topLeftRadius:panel.attachedNotch ? 0:radius
        topRightRadius:panel.attachedNotch ? 0:radius
        bottomLeftRadius:panel.grownCorner; bottomRightRadius:panel.grownCorner // YEMI-Shell: size
        // YEMI-Shell: widget strip grey; YEMI-Shell: resting island grey
        color: panel.geometryExpanded && panel.solidBlack ? "#ff000000" : QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3 || panel.page===8 || panel.page===1 || panel.page===13 || panel.page===9 || panel.page===12 || panel.page===14 || panel.page===11 || panel.page===5 || panel.page===7 || panel.page===10 || panel.page===6 || panel.page===4) ? QsSingletons.IslandTint.island /* YEMI-Shell: island material */
             : QsSingletons.Flags.islandDashboard || IslandConfig.s("shelfMaterial")==="black" || !RenderingState.glassEnabled || ShelfState.lowBatteryMaterial ? "#ff000000":IslandConfig.s("shelfMaterial")==="dynamic" ? "#04000000":"#b8202024"
        border.width:panel.attachedNotch ? 0:1
        border.color: "#12ffffff"
        Behavior on color { ColorAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0 : 220 } }
        Rectangle { anchors.fill: parent; radius: body.radius; topLeftRadius: panel.attachedNotch ? 0 : radius; topRightRadius: panel.attachedNotch ? 0 : radius; visible: opacity > 0.01; opacity: !(panel.geometryExpanded && panel.solidBlack) && QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3 || panel.page===8 || panel.page===1 || panel.page===13 || panel.page===9 || panel.page===12 || panel.page===14 || panel.page===11 || panel.page===5 || panel.page===7 || panel.page===10 || panel.page===6 || panel.page===4) ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 220 } }
            gradient: Gradient { GradientStop { position: 0; color: "#0dffffff" } GradientStop { position: 1; color: "#00ffffff" } } }
        // YEMI-Shell: NotchBar spring: open with a soft spring, close with an ease
        Behavior on width { NumberAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0:(QsSingletons.Flags.islandDashboard ? (panel.geometryExpanded ? 380:260):IslandConfig.s("shelfAnimationMs")); easing.type: QsSingletons.Flags.islandDashboard ? (panel.geometryExpanded ? Easing.OutCubic:Easing.InOutCubic):Easing.OutCubic /* YEMI-Shell: still */ } }
        Behavior on height { NumberAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0:(QsSingletons.Flags.islandDashboard ? (panel.geometryExpanded ? 380:260):IslandConfig.s("shelfAnimationMs")); easing.type: QsSingletons.Flags.islandDashboard ? (panel.geometryExpanded ? Easing.OutCubic:Easing.InOutCubic):Easing.OutCubic /* YEMI-Shell: still */ } }
        
        Rectangle{anchors.fill:parent;anchors.margins:-body.border.width;visible:panel.fadeOn;gradient:Gradient{GradientStop{position:0;color:"#ff000000"}GradientStop{position:.48;color:"#ee000000"}GradientStop{position:.938;color:"#1d000000"}GradientStop{position:1;color:"#1d000000"}}}
        ShelfArtworkTint{id:queueTint;objectName:'queue-art-tint';source:MprisState.expandedArtUrl}
        Rectangle{anchors.fill:parent;radius:body.radius;visible:panel.page===13 && panel.detailWidget==='queue';gradient:Gradient{GradientStop{position:0;color:'transparent'}GradientStop{position:.35;color:'transparent'}GradientStop{position:1;color:queueTint.surfaceColor;Behavior on color{ColorAnimation{duration:320}}}}}
        HoverHandler { id: dashboardHover; onHoveredChanged: panel.pointerChanged(hovered) }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: QsSingletons.Flags.islandDashboard ? 16:22
            opacity: panel.expandedBody ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0:80 } }
            enabled:panel.expandedBody
            spacing: 12

            // YEMI-Shell: design edit: the open card's layouts, along the top
            NotchDesign.DesignRow {
                id: designRow; objectName: "designRow"
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                Layout.bottomMargin: gap*(t-1)
                gap: parent.spacing
                page: panel.page; kind: panel.controlsKind
                shown: QsSingletons.Flags.islandDashboard && panel.expandedBody
                still: SettingsPreferences.accessibility.reduceMotion
            }

            Flickable {
                Layout.fillWidth: true
                visible:(IslandConfig.s("shelfExpandedTabs") && !QsSingletons.Flags.islandDashboard)
                Layout.preferredHeight: visible ? tabs.implicitHeight:0
                contentWidth: tabs.implicitWidth
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                RowLayout {
                    id: tabs
                    Repeater {
                        model: [I18n.tr('Dashboard'), I18n.tr('Weather'), I18n.tr('Performance'), I18n.tr('Media'), I18n.tr('Notifications'), I18n.tr('Camera'),I18n.tr('Files'),I18n.tr('Clipboard'),I18n.tr('Widgets'),I18n.tr('Lyrics'),I18n.tr('Audio'),I18n.tr('Activities'),I18n.tr('Stay Awake')]
                        delegate: IslandButton {
                            required property string modelData
                            required property int index
                            text: modelData
                            checkable: true
                            checked: panel.page === index
                            onClicked: panel.selectPage(index)
                            padding: 7
                            background: Rectangle {
                                radius: height / 2
                                color: parent.checked ? "#30ffffff" : parent.hovered ? "#26ffffff" : "transparent"
                                border.color: parent.checked ? "#36ffffff" : "transparent"
                            }
                            contentItem: Text { font.family: sfText.name;
                                text: modelData
                                color: "#f1f5ff"
                                horizontalAlignment: Text.AlignHCenter
                                verticalAlignment: Text.AlignVCenter
                                font.pixelSize: 12
                                font.weight: parent.checked ? Font.DemiBold : Font.Normal
                            }
                        }
                    }
                }
            }

            Item {
                id: pageFrame;clip:true
                Layout.fillWidth: true
                Layout.fillHeight: true
                Item {
                    id:pageContent
                    anchors.fill:parent
                    Repeater {
                        model:15
                        delegate:Loader {
                            required property int index
                            // Layout at the destination size, never the intermediate morph size.
                            width:Math.max(1,panel.pageBodyWidth(index)-44-2*body.border.width)
                            height:Math.max(1,panel.pageBodyHeight(index)-44-2*body.border.width-((IslandConfig.s("shelfExpandedTabs") && !QsSingletons.Flags.islandDashboard) ? tabs.implicitHeight+12:0))
                            x:(parent.width-width)/2
                            asynchronous:index!==0
                            active:!!panel.visitedPages[index]
                            visible:panel.page===index
                            enabled:visible && panel.expandedBody
                            sourceComponent:[notchHome /* YEMI-Shell: one Home */,forecast,performance,notchMusic /* YEMI-Shell: one media player */,notifications,cameraFull,tray,clipboard,library,lyrics,audioApps,activities,awake,widgetDetail,storage][index]
                        }
                    }
                }
            }
        }
        // YEMI-Shell: design edit: the pencil in the corner the cards leave free
        NotchDesign.DesignKey { objectName: "designKey"; row: designRow
            anchors.right: parent.right; anchors.rightMargin: 3+17*designRow.t
            anchors.top: parent.top; anchors.topMargin: 3+17*designRow.t }
    }

    Item {
        id:navigation
        anchors.horizontalCenter:parent.horizontalCenter
        y:body.height+18
        implicitWidth:ShelfNavigation.shown ? navigationGroups.implicitWidth:0;implicitHeight:ShelfNavigation.shown ? 40:0
        opacity:ShelfNavigation.shown && panel.expandedBody && body.height>panel.bodyHeight-4 ? 1:0
        visible:opacity>0.001 && !QsSingletons.Flags.islandDashboard;enabled:panel.expandedBody && ShelfNavigation.shown // YEMI-Shell: NotchBar home has its own top row
        Behavior on opacity{NumberAnimation{duration:SettingsPreferences.accessibility.reduceMotion ? 0:120}}
        HoverHandler{onHoveredChanged:panel.pointerChanged(hovered)}
        RowLayout{id:navigationGroups;anchors.centerIn:parent;spacing:8
            Rectangle{implicitWidth:navigationRow.implicitWidth+12;implicitHeight:40;radius:20;color:'#b51b1b20';border.width:1;border.color:'#20ffffff'
                RowLayout{id:navigationRow;anchors.centerIn:parent;spacing:6
                    ShelfButton{objectName:'navigation-home';implicitWidth:34;implicitHeight:32;flat:true;iconSize:17;foreground:selected ? ShelfStyle.primary:ShelfStyle.secondary;icon:'notch/home.svg';accessibleLabel:I18n.tr('Home');selected:![6,8].includes(panel.page);onClicked:panel.selectPage(0)}
                    ShelfButton{objectName:'navigation-tray';visible:!ShelfNavigation.trayOnlyWithFiles || ShelfState.items.length>0;implicitWidth:badge>0 ? Math.max(34,15+String(badge).length*6+10):34;implicitHeight:32;flat:true;iconSize:17;foreground:selected ? ShelfStyle.primary:ShelfStyle.secondary;icon:'notch/inbox.svg';accessibleLabel:I18n.tr('File tray');badge:ShelfState.items.length;selected:panel.page===6;onClicked:panel.selectPage(6)}
                    ShelfButton{objectName:'navigation-widgets';iconOpacity:.55;visible:ShelfNavigation.widgetsShown;implicitWidth:34;implicitHeight:32;flat:true;iconSize:17;foreground:selected ? ShelfStyle.primary:ShelfStyle.secondary;icon:'notch/grid.svg';accessibleLabel:I18n.tr('Widgets');selected:panel.page===8;onClicked:panel.selectPage(8)}
                }
            }
            Rectangle{visible:ShelfNavigation.favorites.length>0;implicitWidth:favoriteRow.implicitWidth+12;implicitHeight:40;radius:20;color:'#b51b1b20';border.width:1;border.color:'#20ffffff'
                RowLayout{id:favoriteRow;anchors.centerIn:parent;spacing:6
                    Repeater{model:ShelfNavigation.favorites
                        ShelfButton{required property string modelData;objectName:'navigation-favorite-'+modelData;implicitWidth:34;implicitHeight:32;flat:true;iconSize:17;foreground:selected ? ShelfStyle.primary:ShelfStyle.secondary;icon:modelData.startsWith('app:') ? '':'notch/'+(ShelfNavigation.find(modelData)?.icon || 'grid')+'.svg';accessibleLabel:ShelfNavigation.find(modelData)?.title || '';onClicked:ShelfNavigation.activate(modelData)
                            Image{visible:modelData.startsWith('app:');anchors.centerIn:parent;width:18;height:18;source:visible ? IconResolver.forAppId(modelData.substring(4)):'';fillMode:Image.PreserveAspectFit;sourceSize:Qt.size(36,36)}
                        }
                    }
                }
            }
        }
    }
    // YEMI-Shell: NotchBar nav: floating icon bar under the dashboard
    property string notchViewRequest: ""
    // YEMI-Shell: NotchBar music: the Droppy-style card on the Music page
    property int musicWidth: 444
    property int extWidth: 688   // YEMI-Shell: Extensions page size (extensions.js size)
    property int extHeight: 140
    property int musicHeight: 194
    Component { id: notchMusic; NotchMusic.NotchMusic {
        shown: panel.expanded && panel.page===3
        // YEMI-Shell: NotchBar music fixed size: always the YEMI SHELL player's size
        u: 1
        onWantSizeChanged: { panel.musicWidth = wantSize.width; panel.musicHeight = wantSize.height }
        Component.onCompleted: { panel.musicWidth = wantSize.width; panel.musicHeight = wantSize.height }
    } }
    property string controlsKind: "display" // YEMI-Shell: which card page 13 shows
    function notchGo(page, view){ if(page===13)panel.controlsKind=view; panel.selectPage(page); if(page===0){ panel.notchViewRequest=""; panel.notchViewRequest=view } }
    Rectangle {
        id: notchNav; objectName: "notchNav"
        anchors.horizontalCenter: parent.horizontalCenter
        y: body.height+14
        width: notchNavRow.implicitWidth+12; height: 44; radius: 22
        color: "#e60c0c0e"; border.width: 1; border.color: "#1fffffff"
        opacity: QsSingletons.Flags.islandDashboard && panel.expandedBody && body.height>panel.bodyHeight-4 ? 1:0
        visible: opacity>0.001; enabled: visible
        Behavior on opacity{NumberAnimation{duration:SettingsPreferences.accessibility.reduceMotion ? 0:160}}
        HoverHandler{onHoveredChanged:panel.pointerChanged(hovered)}
        RowLayout {
            id: notchNavRow; anchors.centerIn: parent; spacing: 4
            Repeater {
                // YEMI-Shell: widget strip tab row: the strip has its own row (owner, 2026-12-24)
                model: panel.notchView==="widgets" && panel.page===0 ? [
                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},
                    {key:"strip",page:0,view:"widgets",icon:"layout",label:"Widgets"},
                    {key:"music",page:3,view:"",icon:"music",label:"Music"},
                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},
                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},
                    {key:"edit",page:-1,view:"",icon:"edit-2",label:"Edit",action:"edit"},
                    {key:"add",page:-1,view:"",icon:"plus",label:"Add",action:"add"}] : [
                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},
                    {key:"strip",page:0,view:"widgets",icon:"layout",label:"Widgets"},
                    {key:"music",page:3,view:"",icon:"music",label:"Music"},
                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},
                    {key:"notifications",page:4,view:"",icon:"bell",label:"Notifications"},
                    {key:"tray",page:6,view:"",icon:"inbox",label:"File tray"},
                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},
                    {key:"widgets",page:8,view:"",icon:"grid",label:"Extensions"}]
                ShelfButton {
                    required property var modelData
                    readonly property bool here: modelData.action ? (modelData.action==="edit" ? QsSvc.WidgetStrip.editing : QsSvc.WidgetStrip.adding)
                        : panel.page===modelData.page && (modelData.page!==0 || (panel.notchView==="stats" ? modelData.view==="home" : panel.notchView===modelData.view))
                    objectName: "notchNav-"+modelData.key
                    implicitHeight: 34; Layout.preferredWidth: here ? implicitWidth : 38
                    flat: true; iconSize: 16; selected: here; selectedColor: "#2effffff"
                    foreground: here ? "white" : "#a6a6ad"
                    icon: "notch/"+modelData.icon+".svg"; text: here ? (modelData.action==="edit" ? "Done" : modelData.label) : ""
                    accessibleLabel: modelData.label
                    badge: modelData.key==="tray" && !here ? ShelfState.items.length : 0
                    Behavior on Layout.preferredWidth{NumberAnimation{duration:SettingsPreferences.accessibility.reduceMotion ? 0:180;easing.type:Easing.OutCubic}}
                    onClicked: modelData.action==="edit" ? QsSvc.WidgetStrip.toggleEdit()
                             : modelData.action==="add" ? QsSvc.WidgetStrip.toggleAdd()
                             : panel.notchGo(modelData.page, modelData.view)
                }
            }
        }
    }
    Connections{target:ShelfNavigation;function onWidgetsShownChanged(){if(!ShelfNavigation.widgetsShown && panel.page===8)panel.selectPage(0)}}
    Connections{target:ShelfState;function onItemsChanged(){if(ShelfNavigation.trayOnlyWithFiles && !ShelfState.items.length && panel.page===6)panel.selectPage(0)}}
    property double navigationSwipeAt:0
    function navigationSwipe(delta){
        if(!ShelfNavigation.gestures || Math.abs(delta)<12 || Date.now()-navigationSwipeAt<400)return
        navigationSwipeAt=Date.now()
        const pages=[0];if(!ShelfNavigation.trayOnlyWithFiles || ShelfState.items.length)pages.push(6);if(ShelfNavigation.widgetsShown)pages.push(8)
        const current=Math.max(0,pages.indexOf(panel.page));panel.selectPage(pages[(current+(delta<0 ? 1:pages.length-1))%pages.length])
    }
    WheelHandler{parent:body;acceptedDevices:PointerDevice.TouchPad;onWheel:event=>{if(Math.abs(event.angleDelta.x)>Math.abs(event.angleDelta.y)){panel.navigationSwipe(event.angleDelta.x);event.accepted=true}else event.accepted=false}}
    Component{id:storage; /* YEMI-Shell: Storage page */ NotchStorage.NotchStorage{u:1}}
    Component {id:tray; /* YEMI-Shell: File tray page */ NotchTray.NotchTray{u:1}}
    Component {id:clipboard; /* YEMI-Shell: Clipboard page */ NotchClip.NotchClip{u:1}}
    Component {id:library; /* YEMI-Shell: Extensions page */ Ext.Extensions{
        u:1
        onWantSizeChanged:{panel.extWidth=wantSize.width;panel.extHeight=wantSize.height}
        Component.onCompleted:{panel.extWidth=wantSize.width;panel.extHeight=wantSize.height}
        onOpenPage:page=>panel.selectPage(page)
        onOpenView:(page,view)=>panel.notchGo(page,view) // YEMI-Shell: Extensions view
        toolRequest:ShelfState.yemiToolRequest // YEMI-Shell: two at once
        onToolTaken:ShelfState.yemiToolRequest=""
        onCloseIsland:ShelfState.closeRequested()
        onAction:key=>{ShelfState.closeRequested();if(key==="emoji")EmojiState.toggle(true);else if(key==="settings")SettingsLauncher.open("")}
    }}
    Component{id:widgetDetail; /* YEMI-Shell: Display and Volume cards */ NotchControls.NotchControls{u:1;kind:panel.controlsKind}}
    Component {id:lyrics; /* YEMI-Shell: AI page */ NotchAi.NotchAi{u:1}}
    Component {id:audioApps; /* YEMI-Shell: Sound sources page */ NotchSound.NotchSound{u:1}}
    Component {id:awake; /* YEMI-Shell: Stay awake page */ NotchAwake.NotchAwake{u:1}}
    Component {id:activities; /* YEMI-Shell: Live activities page */ NotchLive.NotchLive{u:1;hub:panel.hub;onOpenPage:page=>panel.selectPage(page)}}

    Component{id:performance;Item{}} // YEMI-Shell: one Stats (the owner's card; selectPage(2) opens it)

    function clockText(seconds) {
        const value = Math.max(0, Math.floor(seconds))
        return Math.floor(value / 60) + ":" + String(value % 60).padStart(2, "0")
    }

    component SectionCard: Rectangle {
        radius: 14
        color: "#151515"
        border.color: "#24ffffff"
    }


    Component{id:notifications; /* YEMI-Shell: Notifications page */ NotchNotif.NotchNotif{u:1}}

    component ForecastCell: ColumnLayout {
        required property string heading
        required property int code
        required property string temperature
        property string low: ""
        property bool daytime: true
        spacing: 7
        Text { font.family: sfText.name; Layout.alignment: Qt.AlignHCenter; text: heading; color: "#b8b8c0"; font.pixelSize: 11 }
        WeatherArt {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: 38; Layout.preferredHeight: 34
            code: parent.code; daytime: parent.daytime
        }
        Text { font.family: sfText.name; Layout.alignment: Qt.AlignHCenter; text: temperature; color: "white"; font.pixelSize: 13; font.weight: Font.DemiBold }
        Text { font.family: sfText.name; Layout.alignment: Qt.AlignHCenter; text: low; visible: !!low; color: "#888890"; font.pixelSize: 11 }
    }

    Component{id:forecast; /* YEMI-Shell: Weather page */ NotchWeather.NotchWeather{u:1}}

    Component{id:cameraFull; /* YEMI-Shell: Camera mirror page */ NotchCamera.NotchCamera{u:1}}
}
