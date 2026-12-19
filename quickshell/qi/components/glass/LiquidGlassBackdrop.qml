// From Quickintosh (GPL-3.0-or-later), components/glass/LiquidGlassBackdrop.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.
import QtQuick
import Quickshell
import qs.qi.services

Item {
    id: root

    property string wallpaperPath: ""
    property string element: ""
    property color tint: Theme.glassTintFor(root.element)
    property size screenSize: Qt.size(1920, 1080)
    property point windowPosition: Qt.point(0, 0)

    property Item frozenSource: null
    property bool captureWindows: true
    property bool showDesktopItems: root.monitorName === "" || (Quickshell.screens.length > 0 && root.monitorName === Quickshell.screens[0].name)
    property bool showDesktopWidgets: true
    property real windowOpacity: 1.0
    property var windowOpacityByClass: ({})
    property string excludedAddress: ""
    property int excludedPid: 0
    property string monitorName: ""
    property rect captureRegion: glassRegion
    property rect glassRegion: Qt.rect(0, 0, 0, 0)
    property var quads: []
    property bool ready: true
    property bool retained:false
    property bool warm: false
    property bool instantReveal: false
    property int captureInterval: 400

    property real blurRadius: Theme.glassValue(root.element, "blurRadius")
    property real blurDownscale: RenderingState.blurScale
    property real aa: GlassTracker.backdropScale

    readonly property Item blurSource: RenderingState.blurEnabled ? blurFinal:fb
    // Glyph refraction needs the crisp scene, not the panel frosting pass.
    readonly property Item glyphSource: fb
    readonly property bool captureSettled: warm && (!captureWindows || (windowsLoader.item !== null && windowsLoader.item.latched))
    readonly property string shaderDir: (Quickshell.shellDir + "/qi") + "/assets/shaders/liquidglass/"

    function registerQuad(q) {
        if (root.quads.indexOf(q) === -1)
            root.quads.push(q)
        regionTimer.restart()
    }

    function unregisterQuad(q) {
        var i = root.quads.indexOf(q)
        if (i !== -1)
            root.quads.splice(i, 1)
        regionTimer.restart()
    }

    function invalidateRegion() {
        regionTimer.restart()
    }

    function recomputeRegion() {
        var x0 = 1e9
        var y0 = 1e9
        var x1 = -1e9
        var y1 = -1e9
        var any = false
        for (var i = 0; i < root.quads.length; i++) {
            var q = root.quads[i]
            if (!q.visible || q.width <= 0 || q.height <= 0)
                continue
            any = true
            x0 = Math.min(x0, q.screenPosition.x)
            y0 = Math.min(y0, q.screenPosition.y)
            x1 = Math.max(x1, q.screenPosition.x + q.width)
            y1 = Math.max(y1, q.screenPosition.y + q.height)
        }
        var r = any ? Qt.rect(x0, y0, x1 - x0, y1 - y0) : Qt.rect(0, 0, 0, 0)
        if(!any && !root.ready)return
        if (r.x !== root.glassRegion.x || r.y !== root.glassRegion.y || r.width !== root.glassRegion.width || r.height !== root.glassRegion.height)
            root.glassRegion = r
    }

    onReadyChanged: {
        if(ready)retained=true
        if(ready)Qt.callLater(function(){RenderingState.register(root.Window.window,root.element)})
        if (ready)
            warmTimer.restart()
    }

    // Clear the complete offscreen chain after a workspace settles. Partial
    // source damage must not retain a strip of an outgoing window.
    Connections {
        target: GlassTracker
        function onFastChanged() { if(!GlassTracker.fast && root.ready)settledUpdate.restart() }
        function onSnapshotSerialChanged() { if(!GlassTracker.fast && root.ready)settledUpdate.restart() }
    }
    Timer { id:settledUpdate;interval:0;onTriggered:{fb.scheduleUpdate();blurIntermediate.scheduleUpdate();blurFinal.scheduleUpdate()} }
    Timer {
        id: regionTimer
        interval: 0
        onTriggered: root.recomputeRegion()
    }

    Timer {
        id: warmTimer
        interval: 0
        running: root.ready
        onTriggered: {root.warm = true;fb.scheduleUpdate();blurIntermediate.scheduleUpdate();blurFinal.scheduleUpdate()}
    }

    width: 0
    height: 0

    Item {
        id: scene
        width: root.screenSize.width
        height: root.screenSize.height

        readonly property string outputName: root.monitorName || Quickshell.screens[0]?.name || ""
        readonly property bool useEngine: !WallpaperSettings.sharedVideos[outputName] && !GlassWallpaper.preview && !!WallpaperSettings.projectFor(outputName) && WallpaperSettings.options.videoEnabled
        readonly property string animatedPath:useEngine ? "engine:"+outputName : WallpaperSettings.videoFor(outputName) || (GlassWallpaper.videoActive ? ShellConfig.options.wallpaper.videoPath:'')
        Loader {
            id:animatedBackground
            anchors.fill:parent
            active:root.ready && scene.animatedPath!=='' && !root.frozenSource
            sourceComponent:AnimatedBackdrop{path:scene.animatedPath;playing:GlassWallpaper.videoPlaying && ShellConfig.options.wallpaper.videoEnabled}
        }
        WallpaperCrossfade {
            visible:!animatedBackground.item?.hasFrame
            anchors.fill: parent
            path: WallpaperSettings.pathFor(root.monitorName) || root.wallpaperPath
            targetSize: Qt.size(scene.width, scene.height)
        }

        Rectangle{anchors.fill:parent;color:"black";opacity:ShellConfig.options.wallpaper.dim}
        // YEMI-Shell: desktop icons and widgets behind the glass come with the
        // desktop-widgets phase (docs/QUICKINTOSH-IMPORT.md, phase 5); until then
        // this loads nothing and the glass shows the wallpaper (and windows).
        Loader {
            anchors.fill: parent
            source: Qt.resolvedUrl("DesktopSnapshot.qml")
            active: false
            onLoaded: { item.shown = Qt.binding(() => root.ready && root.showDesktopItems); item.widgetsShown = Qt.binding(() => root.ready && root.showDesktopWidgets) }
        }

        Loader {
            id: windowsLoader
            anchors.fill: parent
            active: (root.ready || root.retained) && root.captureWindows
            sourceComponent: GlassWindows {
                capturing:root.ready
                excludedAddress: root.excludedAddress
                excludedPid: root.excludedPid
                monitorName: root.monitorName
                region: root.captureRegion
                windowOpacity: root.windowOpacity
                opacityByClass: root.windowOpacityByClass
                captureInterval: root.captureInterval
            }
        }

        Rectangle {
            anchors.fill: parent
            color: root.tint
        }
    }

    ShaderEffectSource {
        id: fb
        visible: false
        live: root.ready
        sourceItem: root.frozenSource || scene
        hideSource: root.frozenSource === null
        textureSize: Qt.size(root.screenSize.width * root.aa, root.screenSize.height * root.aa)
    }

    ShaderEffect {
        id: blurH
        visible: false
        width: root.screenSize.width * root.aa * root.blurDownscale
        height: root.screenSize.height * root.aa * root.blurDownscale
        property variant u_in: fb
        property vector2d u_direction: Qt.vector2d(1.0, 0.0)
        property vector2d u_resolution: Qt.vector2d(fb.textureSize.width, fb.textureSize.height)
        property real u_radius: root.blurRadius
        vertexShader: Qt.resolvedUrl(root.shaderDir + "LiquidGlassBlur.vert.qsb")
        fragmentShader: Qt.resolvedUrl(root.shaderDir + "LiquidGlassBlur.frag.qsb")
    }

    ShaderEffectSource {
        id: blurIntermediate
        visible: false
        live: root.ready && RenderingState.blurEnabled
        sourceItem: blurH
        textureSize: Qt.size(blurH.width, blurH.height)
    }

    ShaderEffect {
        id: blurV
        visible: false
        width: blurH.width
        height: blurH.height
        property variant u_in: blurIntermediate
        property vector2d u_direction: Qt.vector2d(0.0, 1.0)
        property vector2d u_resolution: Qt.vector2d(fb.textureSize.width, fb.textureSize.height)
        property real u_radius: root.blurRadius
        vertexShader: Qt.resolvedUrl(root.shaderDir + "LiquidGlassBlur.vert.qsb")
        fragmentShader: Qt.resolvedUrl(root.shaderDir + "LiquidGlassBlur.frag.qsb")
    }

    ShaderEffectSource {
        id: blurFinal
        visible: false
        live: root.ready && RenderingState.blurEnabled
        sourceItem: blurV
        textureSize: Qt.size(blurV.width, blurV.height)
    }
}
