pragma ComponentBehavior: Bound

import QtQuick
import "."
import "../../../config" as QsConfig

/**
 * iNiR's VisualizerPlayer visualizer stack, packaged so the pill's now-playing
 * card and the music panel render identical output: the wave/bars renderer
 * pinned to the bottom 40% of the host card, then the readability gradient iNiR
 * layers over it. Both sit behind the host's own content — anchor this item to
 * the card and keep the content painting after it.
 *
 * Geometry, parameters and colors mirror
 * iNiR/modules/mediaControls/presets/VisualizerPlayer.qml 1:1, with one
 * substitution: iNiR tints from the album art's dominant color, which this
 * shell does not extract, so the wallpaper-derived accent
 * (Appearance.colors.colPrimary) stands in at iNiR's exact intensities
 * (low 0.7 / med 0.9 / high 1.0, wave 0.8).
 *
 * The CavaProcess here is the only cava subscriber either surface owns, so both
 * surfaces share the single process in services/CavaService.qml — never spawn a
 * second one.
 */
Item {
    id: root

    /// Host has a track to visualize and Flags.mediaCavaWave is on.
    property bool enabled: false
    /// Playback is actually running; drives both the renderer and the cava subscription.
    property bool live: false
    /// "wave" | "bars" — see Flags.mediaCavaStyle.
    property string style: "wave"

    readonly property string actualStyle: root.style === "bars" ? "bars" : "wave"
    /// Stand-in for iNiR's playerBase.artDominantColor.
    readonly property color accent: QsConfig.Appearance.colors.colPrimary

    visible: root.enabled

    CavaProcess {
        id: cavaProc
        // iNiR subscribes while the widget is enabled, visible and playing.
        active: root.enabled && root.live
    }

    // Wave visualizer (iNiR VisualizerPlayer: visualizerType === "wave")
    WaveVisualizer {
        visible: root.actualStyle === "wave"
        anchors { left: parent.left; right: parent.right }
        y: parent.height - height
        height: parent.height * 0.4
        live: root.live
        points: cavaProc.points
        maxVisualizerValue: 1000
        smoothing: 2
        color: Qt.alpha(root.accent, 0.8)
    }

    // Bar visualizer (VU meter; visualizerType === "bars")
    CavaVisualizer {
        visible: root.actualStyle === "bars"
        anchors { left: parent.left; right: parent.right }
        y: parent.height - height
        height: parent.height * 0.4
        live: root.live
        points: cavaProc.points
        maxVisualizerValue: 1000
        smoothing: 2
        barCount: 32
        barSpacing: 2
        barRadius: 2
        barMinHeight: 1
        colorLow: Qt.alpha(root.accent, 0.7)
        colorMed: Qt.alpha(root.accent, 0.9)
        colorHigh: root.accent
    }

    // Gradient overlay for readability (iNiR VisualizerPlayer)
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Vertical
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.7; color: Qt.alpha("black", 0.5) }
            GradientStop { position: 1.0; color: Qt.alpha("black", 0.3) }
        }
    }
}
