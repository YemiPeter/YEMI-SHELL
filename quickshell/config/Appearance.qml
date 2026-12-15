pragma Singleton

import Quickshell
import QtQuick 6.10
import "../singletons" as QsSingletons
import qs.compositor
import "functions"
import "theme/moods"

Singleton {
    /// Blur/effect layers on (read by WaveVisualizer).
    readonly property bool effectsEnabled: true

    // === Theme Adapter (Section 8) ===

    /// Resolve the active mood singleton (LightMood or DarkMood).
    readonly property var activeMood: QsSingletons.Flags.systemMood === "light" ? LightMood : DarkMood

    /// Whether the palette source is dynamic (wallpaper-derived) vs static.
    readonly property bool isDynamic: QsSingletons.Flags.paletteMode !== "static"

    /// Static mode + grayscale accent toggle (forces neutral gray accents).
    readonly property bool isGrayscaleStatic: !isDynamic && QsSingletons.Flags.staticGrayscaleAccents

    // --- Aurora glass style --------------------------------------------
    // When active, layer surfaces become translucent so the wallpaper shows
    // through (the "aurora" look). Driven by Flags.themeStyle === "aurora",
    // hard-gated to Hyprland: the Glass pipeline relies on Hyprland's layer
    // rendering, so a synced "aurora" themeStyle must never activate Glass on
    // Niri (or any unknown compositor) — there the pill stays fully solid.
    readonly property bool auroraEverywhere: QsSingletons.Flags.themeStyle === "aurora" && Compositor.isHyprland
    readonly property real _auroraLightFactor: auroraEverywhere && QsSingletons.Flags.systemMood !== "dark" ? 0.75 : 1.0

    readonly property var aurora: {
        const subSurface = 0.42 * _auroraLightFactor;
        return {
            subSurface: subSurface,
            layerTransparentize: 0.32 * _auroraLightFactor,
            colSubSurface: ColorUtils.transparentize(yemiCardTopBase, subSurface)
        };
    }

    /// Raw Material 3 palette — always from Dyn (accent source even in static mode).
    readonly property var m3: QsSingletons.Dyn.active

    // --- Resolved Yemi compatibility tokens ---------------------------
    // Dynamic: wallpaper-derived via Dyn. Static: solid mood surfaces.
    // Text colors are run through ColorUtils.ensureReadable() for contrast.
    readonly property color yemiTileBgBase: QsSingletons.Dyn.schemeValid ? (isDynamic ? QsSingletons.Dyn.surface : activeMood.tileBg) : activeMood.tileBg
    readonly property color yemiCardTopBase: QsSingletons.Dyn.schemeValid ? (isDynamic ? QsSingletons.Dyn.surfaceContainerHigh : activeMood.cardTop) : activeMood.cardTop
    readonly property color yemiCardBotBase: QsSingletons.Dyn.schemeValid ? (isDynamic ? QsSingletons.Dyn.surfaceContainerLow : activeMood.cardBot) : activeMood.cardBot

    // Aurora transparentizes the base surfaces so the wallpaper shows through.
    readonly property color yemiTileBg: auroraEverywhere ? ColorUtils.transparentize(yemiTileBgBase, aurora.layerTransparentize) : yemiTileBgBase
    readonly property color yemiCardTop: auroraEverywhere ? ColorUtils.transparentize(yemiCardTopBase, aurora.layerTransparentize) : yemiCardTopBase
    readonly property color yemiCardBot: auroraEverywhere ? ColorUtils.transparentize(yemiCardBotBase, aurora.layerTransparentize) : yemiCardBotBase
    /// Canonical surface alpha — SINGLE source of truth for pill/bar/popup
    /// solidity. One knob, applied everywhere so once it is solid, everything
    /// is solid. Niri has no layer-blur backends wired, so every surface there
    /// renders fully solid regardless of Flags.pillOpacity. On Hyprland the
    /// Look → Pill opacity stepper is honored ONLY while aurora (Glass mode) is
    /// active — solid mode is always fully opaque, no matter the slider value.
    /// This replaces the two previously-duplicated `pillAlpha` copies
    /// (Pill.qml / Bar.qml).
    readonly property real pillAlpha: Compositor.isNiri
        ? 1.0
        : (QsSingletons.Theme.auroraActive ? QsSingletons.Flags.pillOpacity : 1.0)

    /// Resolved pill/bar/popup surface color (solid base @ pillAlpha). Every bar
    /// cluster and popup reads this token so the solid/translucent look is uniform
    /// and driven from this one definition. Uses cardBotBase (never
    /// aurora-transparentized) so the alpha is applied exactly once — matching the
    /// pill body's rule for Glass mode.
    readonly property color yemiSurface: Qt.rgba(yemiCardBotBase.r, yemiCardBotBase.g, yemiCardBotBase.b, pillAlpha)

    readonly property color yemiCream: QsSingletons.Dyn.schemeValid ? ColorUtils.ensureReadable(QsSingletons.Dyn.onSurface, yemiTileBg) : activeMood.cream
    readonly property color yemiBright: QsSingletons.Dyn.schemeValid ? ColorUtils.ensureReadable(QsSingletons.Dyn.onSurface, yemiTileBg) : activeMood.bright
    readonly property color yemiSubtle: QsSingletons.Dyn.schemeValid ? ColorUtils.ensureReadable(QsSingletons.Dyn.onSurfaceVariant, yemiTileBg) : activeMood.subtle
    readonly property color yemiDim: QsSingletons.Dyn.schemeValid ? ColorUtils.ensureReadable(QsSingletons.Dyn.outline, yemiTileBg) : activeMood.dim
    readonly property color yemiFaint: QsSingletons.Dyn.schemeValid ? ColorUtils.ensureReadable(QsSingletons.Dyn.outlineVariant, yemiTileBg) : activeMood.faint
    // ⚠️ DESIGN LOCK — keep the schemeValid/isDynamic fallback chain (sibling
    // token convention, lines above; Ricelin parity: dyn ? Dyn.outlineVariant :
    // mood border). Static/no-scheme must resolve to activeMood.border and must
    // NOT leak the dynamic token. Do not simplify this back to a bare
    // Dyn.outlineVariant read. Context: audits/06-pill-ui-border-drift.md.
    readonly property color yemiBorder: QsSingletons.Dyn.schemeValid ? (isDynamic ? QsSingletons.Dyn.outlineVariant : activeMood.border) : activeMood.border
    readonly property color yemiPrimary: isGrayscaleStatic ? "#a0a0a0" : QsSingletons.Dyn.primary
    readonly property color yemiPrimaryContainer: isGrayscaleStatic ? "#505050" : QsSingletons.Dyn.primaryContainer

    // --- Flame string tokens (always #rrggbb) -------------------------
    // Read from yemiPrimary/yemiPrimaryContainer so the grayscale override
    // propagates to the flame canvas too.
    readonly property string flameInk: ColorUtils.colorToHex(yemiPrimary)
    readonly property string flameEmber: ColorUtils.colorToHex(yemiPrimaryContainer)
    readonly property string flameBurn: ColorUtils.colorToHex(yemiPrimaryContainer)
    readonly property string flameTip: ColorUtils.colorToHex(yemiPrimary)
}