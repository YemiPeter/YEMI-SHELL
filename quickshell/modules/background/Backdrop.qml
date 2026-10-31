import QtQuick
import QtQuick.Effects
import QtMultimedia
import Quickshell
import Quickshell.Wayland
import qs.compositor
import "../common/widgets"
import "../../singletons" as QsSingletons

PanelWindow {
    id: root

    required property var modelData
    screen: root.modelData

    anchors {
        top: true
        left: true
        right: true
        bottom: true
    }

    color: "transparent"
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "quickshell:yBackdrop"
    exclusionMode: ExclusionMode.Ignore

    mask: Region { width: 0; height: 0 }

    readonly property real dim: (QsSingletons.Flags.backdropEnable && QsSingletons.Flags.backdropEffects) ? QsSingletons.Flags.backdropDim : 0
    readonly property real vignette: (QsSingletons.Flags.backdropEnable && QsSingletons.Flags.backdropEffects && QsSingletons.Flags.backdropVignetteEnable) ? QsSingletons.Flags.backdropVignette : 0
    readonly property real vr: QsSingletons.Flags.backdropVignetteRadius
    readonly property real vignetteInner: 1.0 - root.vr

    readonly property string effectiveWallpaper: QsSingletons.WallpaperState.current
    readonly property string _wpPath: root.effectiveWallpaper || ""
    readonly property bool isVideo: {
        const lower = root._wpPath.toLowerCase();
        return lower.endsWith(".mp4") || lower.endsWith(".webm") || lower.endsWith(".mkv")
            || lower.endsWith(".avi") || lower.endsWith(".mov");
    }
    readonly property bool isGif: root._wpPath.toLowerCase().endsWith(".gif");
    readonly property bool isAnimated: root.isVideo || root.isGif;

    // Animated picks (video) are owned by mpvpaper when the engine flag is on:
    // mpv hardware-decodes in its own process on a layer-shell background
    // surface, outside quickshell's render loop. Videos have no QML fallback,
    // so the QML image layer hides entirely in that case. GIF playback in the
    // backdrop has been removed — skwd-wall v2 owns animated wallpapers.
    readonly property bool mpvpaperOwns: QsSingletons.Flags.wallpaperVideoEngine && root.isAnimated

    // Whether the QML-rendered image is actually shown.
    // Niri: QML *is* the wallpaper, always show it — except animated picks
    // owned by mpvpaper, which render on their own layer surface.
    // Hyprland: awww paints the real wallpaper; the QML backdrop is Niri-only
    // and does not render here, so the image layer is never shown.
    readonly property bool showImageLayer: Compositor.isNiri
                                           && !root.isAnimated
    readonly property bool showVideoLayer: Compositor.isNiri
                                          && root.isVideo
    readonly property bool showGifLayer: Compositor.isNiri
                                        && root.isGif

    // Niri-only backdrop layer. On Hyprland, awww owns the wallpaper and the
    // QML overlay must not run (no parallax, no crossfader, no effects).
    visible: QsSingletons.Flags.backdropEnable && Compositor.isNiri

    Item {
        id: wallContainer

        // Blur edge compensation. MultiEffect's blur kernel has no pixels to
        // sample beyond the edge of its own item, so a screen-sized source
        // renders its outer blurMax px unblurred. Oversizing this container by
        // blurMax on every side gives the kernel real source data out there;
        // the Niri layer surface clips the surplus back to the screen.
        // Invariant: this must stay >= wallFx.blurMax (both are tied to this
        // one constant below) or the unblurred rim returns.
        // The children must NOT re-apply this margin: they fill this container
        // and therefore already inherit the overscan. Adding it again would
        // double the overscan and — because wallFx fills this container, not
        // `wall` — make the effect's source larger than the effect itself,
        // which would rescale the wallpaper.
        readonly property int blurOverflow: 64
        anchors {
            fill: parent
            margins: -wallContainer.blurOverflow
        }
        clip: true
        x: 0
        scale: 1.0

        WallpaperCrossfader {
            id: wall
            anchors.fill: parent
            visible: root.showImageLayer
            source: root.effectiveWallpaper !== "" ? (root.effectiveWallpaper.startsWith("file://") ? root.effectiveWallpaper : "file://" + root.effectiveWallpaper) : ""
            fillMode: Image.PreserveAspectCrop
            // Pin the decode to monitor resolution instead of the source's
            // native size: the backdrop is always screen-sized and blurred, so
            // decoding a 4K wallpaper at native size buys no visible detail and
            // costs resampling + VRAM on every change. Unset (Qt.size(0, 0))
            // means "decode at native size".
            sourceSize: Qt.size(root.screen?.width ?? 1920,
                                root.screen?.height ?? 1080)
        }
         Video {
             id: videoWall
             anchors.fill: parent
             visible: root.showVideoLayer
             source: root.showVideoLayer && root.effectiveWallpaper !== ""
                     ? (root.effectiveWallpaper.startsWith("file://") ? root.effectiveWallpaper : "file://" + root.effectiveWallpaper)
                     : ""
             fillMode: VideoOutput.PreserveAspectCrop
             loops: MediaPlayer.Infinite
             autoPlay: true
             muted: true
         }


         AnimatedImage {
             id: gifWall
             anchors.fill: parent
             visible: root.showGifLayer
             source: root.showGifLayer && root.effectiveWallpaper !== ""
                     ? (root.effectiveWallpaper.startsWith("file://") ? root.effectiveWallpaper : "file://" + root.effectiveWallpaper)
                     : ""
             fillMode: Image.PreserveAspectCrop
             playing: true
             cache: false
             asynchronous: true
             sourceSize: Qt.size(root.screen?.width ?? 1920,
                                 root.screen?.height ?? 1080)
         }



    }

    MultiEffect {
        id: wallFx
        // Both source branches below resolve to wallContainer's own bounds:
        // `wall` fills wallContainer (anchors.fill: parent), and the gif path
        // sources wallContainer directly. So filling wallContainer is correct
        // for both branches — do NOT retarget this to `wall`, and do not shrink
        // it to the screen, or the effect would be smaller than its source and
        // Qt would rescale the wallpaper to fit.
        anchors.fill: wallContainer
        source: root.isGif ? gifWall : (root.isVideo ? videoWall : wall)
        // Effects apply to the QML-rendered backdrop, which is Niri-only; an
        // explicit gate here stops blur/saturation/contrast bindings from
        // evaluating at all when the layer itself is off (Hyprland).
        visible: QsSingletons.Flags.backdropEnable && Compositor.isNiri

    // The WallpaperState singleton's `current` change isn't always picked up by
    // the readonly-property binding chain in time (singleton change signals
    // across files can be flaky). Listen explicitly and forward the new path
    // to the crossfader so the QML transition kicks in.
    Connections {
        target: QsSingletons.WallpaperState
        function onCurrentChanged() {
            const path = root.effectiveWallpaper
            wall.source = path !== "" ? (path.startsWith("file://") ? path : "file://" + path) : ""
        }
    }
    Connections {
        target: QsSingletons.Flags
        function onBackdropWallpaperPathChanged() {
            const path = root.effectiveWallpaper
            wall.source = path !== "" ? (path.startsWith("file://") ? path : "file://" + path) : ""
        }
        function onBackdropUseMainWallpaperChanged() {
            const path = root.effectiveWallpaper
            wall.source = path !== "" ? (path.startsWith("file://") ? path : "file://" + path) : ""
        }
    }
        // Blur must not arm until the crossfader has decoded at least one
        // frame: a MultiEffect with blurEnabled over a not-yet-decoded Image
        // renders the source as a solid color frame (the Niri startup race).
        // hasLoadedOnce is a latch set on the crossfader's first successful
        // decode and never reset — not `ready`, which stays true while a NEW
        // wallpaper decodes and would re-trigger the same race on every
        // wallpaper change.
        blurEnabled: QsSingletons.Flags.backdropBlurRadius > 0
                     && (root.isGif ? gifWall.status === Image.Ready
                                    : (root.isVideo ? videoWall.playbackState === MediaPlayer.PlayingState
                                                    : wall.hasLoadedOnce))
        blur: QsSingletons.Flags.backdropBlurRadius / 100.0
        blurMax: wallContainer.blurOverflow
        saturation: QsSingletons.Flags.backdropSaturation / 100.0
        contrast: QsSingletons.Flags.backdropContrast / 100.0
    }

    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.dim
        visible: root.dim > 0
    }

    Item {
        anchors.fill: parent
        visible: root.vignette > 0

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, root.vignette) }
                GradientStop { position: root.vignetteInner; color: "transparent" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Vertical
                GradientStop { position: root.vr; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, root.vignette) }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, root.vignette) }
                GradientStop { position: root.vignetteInner; color: "transparent" }
                GradientStop { position: 1.0; color: "transparent" }
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: root.vr; color: "transparent" }
                GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, root.vignette) }
            }
        }
    }
}
