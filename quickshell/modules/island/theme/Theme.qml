pragma Singleton

import QtQuick
import "../services"
import "../../../singletons" as QsSingletons

// Visual constants: font, palette, geometry and motion.
QtObject {
    // The `fontFamily` config key if set, otherwise the system's default Qt
    // font (chosen by qt6ct, KDE or the platform theme).
    readonly property string fontFamily: Settings.fontFamily !== "" ? Settings.fontFamily : Qt.application.font.family

    readonly property int fontCaption: 10
    readonly property int fontSmall: 11
    readonly property int fontBody: 13
    readonly property int fontTitle: 16
    readonly property int fontDisplay: 34

    // Palette: from the wallpaper theme (YEMI-Shell Dyn), so the island
    // recolours with the wallpaper like the pill. Status colours stay fixed.
    // The island's fill. `islandSolid` is the same colour without glass, for
    // places that use it as a text or icon colour on a bright background.
    readonly property color islandSolid: QsSingletons.Dyn.surface
    readonly property color island: Settings.glass
        ? Qt.rgba(islandSolid.r, islandSolid.g, islandSolid.b, Settings.glassOpacity) : islandSolid
    readonly property color surface: QsSingletons.Dyn.surfaceContainerLow
    readonly property color surfaceRaised: QsSingletons.Dyn.surfaceContainerHigh
    readonly property color border: Qt.rgba(onSurfaceTone.r, onSurfaceTone.g, onSurfaceTone.b, 0.08)
    // Text reads the scheme's on_surface tones directly: Dyn.onSurface reads
    // black at runtime (a QML quirk with on* property names), and the engine's
    // `outline` is too dark for text. latto's grey ramp (primary, secondary,
    // tertiary text) becomes on_surface at full, 72% and 45% strength.
    readonly property var scheme: QsSingletons.Dyn.active || ({})
    readonly property color onSurfaceTone: scheme.on_surface !== undefined ? scheme.on_surface : "#e6e2de"
    readonly property color onSurfaceVariantTone: scheme.on_surface_variant !== undefined ? scheme.on_surface_variant : "#cbc6ba"
    readonly property color text: onSurfaceTone
    readonly property color textSecondary: Qt.rgba(onSurfaceVariantTone.r, onSurfaceVariantTone.g, onSurfaceVariantTone.b, 0.72)
    readonly property color textTertiary: Qt.rgba(onSurfaceVariantTone.r, onSurfaceVariantTone.g, onSurfaceVariantTone.b, 0.45)
    readonly property color accent: QsSingletons.Dyn.primary
    readonly property color red: "#ff453a"
    readonly property color orange: "#ff9f0a"
    readonly property color yellow: "#ffd60a"
    readonly property color green: "#30d158"
    readonly property color cyan: "#64d2ff"
    readonly property color blue: "#0a84ff"
    readonly property color indigo: "#5e5ce6"
    // Agent identity colors; user overrides also support future adapters.
    readonly property color claude: agentColor("claude")
    function agentColor(agent) {
        const name = (agent || "").toLowerCase().trim();
        const key = name === "claude code" ? "claude" : name;
        const overrides = Settings.agentColors || {};
        if (overrides[key]) return overrides[key];
        if (key === "claude") return "#d97757";
        if (key === "kiro") return "#9046ff";
        if (key === "codex") return "#7a9dff";
        return accent;
    }

    // Island geometry (latto's logical px, times the shell's UI scale).
    readonly property real u: QsSingletons.Flags.uiScale > 0 ? QsSingletons.Flags.uiScale : 1
    readonly property int topMargin: Math.round(8 * u)
    readonly property int compactHeight: Math.round(36 * u)
    readonly property int idleWidth: Math.round(210 * u)
    readonly property int activityWidth: Math.round(340 * u)
    readonly property int expandedWidth: Math.round(600 * u)
    readonly property int expandedHeight: Math.round(276 * u)
    readonly property int expandedRadius: Math.round(34 * u)
    readonly property int notificationWidth: Math.round(420 * u)
    readonly property int notificationHeight: Math.round(76 * u)
    readonly property int notificationRadius: Math.round(28 * u)
    // What the island shrinks to before disappearing in fullscreen.
    readonly property int dotSize: Math.round(12 * u)
    readonly property int padding: Math.round(18 * u)
    readonly property int cardRadius: Math.round(18 * u)

    // Motion. Curves are cubic beziers in the [x1, y1, x2, y2, 1, 1] form that
    // Easing.BezierSpline expects.
    readonly property var springCurve: [0.34, 1.36, 0.64, 1, 1, 1]    // overshoots, then settles
    readonly property var settleCurve: [0.3, 1.12, 0.5, 1, 1, 1]      // gentler overshoot
    readonly property var smoothCurve: [0.32, 0.72, 0, 1, 1, 1]       // quick start, soft landing
    readonly property var exitCurve: [0.4, 0, 1, 1, 1, 1]             // accelerates away

    readonly property int expandDuration: 560
    readonly property int collapseDuration: 460
    readonly property int morphDuration: 480
    readonly property int fadeDuration: 200

    // Blur transitions: hidden content sits blurred and sharpens as it
    // appears. Swaps between views (blur-replace) use a lighter blur.
    readonly property real hiddenBlur: 1.0
    readonly property real swapBlur: 0.55
    readonly property int swapDuration: 340

    // Hover debounce: brushing past does not open, leaving always closes.
    readonly property int hoverOpenDelay: 70
    readonly property int hoverCloseDelay: 240
}
