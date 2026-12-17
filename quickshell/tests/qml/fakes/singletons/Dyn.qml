pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/Dyn.qml, modelling the real one:
//  - `active` is the scheme object read from colors.json (keys as written by
//    the theme engine), here a real dark scheme from the owner's wallpaper;
//  - the real `onSurface` property reads black (#000000) at runtime (a QML
//    quirk with on* property names), so the island must not use it;
//  - the engine's `outline` is a very dark tone in dark schemes.
Singleton {
    readonly property var active: ({
        surface: "#090505", surface_container_low: "#100909", surface_container_high: "#201212",
        primary: "#d89799", outline: "#2a1818", outline_variant: "#1c1010",
        on_surface: "#f9f5f5", on_surface_variant: "#eddede"
    })
    readonly property color surface: active.surface
    readonly property color surfaceContainerLow: active.surface_container_low
    readonly property color surfaceContainerHigh: active.surface_container_high
    readonly property color primary: active.primary
    readonly property color outline: active.outline
    readonly property color outlineVariant: active.outline_variant
    readonly property color onSurface: Qt.color("#000000")
    readonly property color onSurfaceVariant: active.on_surface_variant
}
