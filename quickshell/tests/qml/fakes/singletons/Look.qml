pragma Singleton
// Test stand-in for singletons/Look.qml: the same names with the island's solid values (islandstyle.js), so a
// test needs no other file. Keep the names in step with the real one (tests/test_look_fake.py checks).
import QtQuick
import Quickshell

Singleton {
    readonly property string kind: "solid"
    readonly property bool glass: false
    readonly property color stage: "#17181b"
    readonly property color stageTop: "#1b1c20"
    readonly property color cardTop: "#393a41"
    readonly property color cardBottom: "#24252a"
    readonly property color well: "#1f2024"
    readonly property color pill: "#2b2c32"
    readonly property color pillHover: "#3d3e45"
    readonly property color track: "#2a2b30"
    readonly property color groove: "#0d0d10"
    readonly property color line: "#14ffffff"
    readonly property color rim: "#1effffff"
    readonly property color text: "#e8e8ec"
    readonly property color textSoft: "#d6e8e8ec"
    readonly property color textDim: "#8e8e93"
    readonly property color textFaint: "#6b6b70"
    readonly property color ink: "#111111"
    readonly property color accent: "#ff6b4a"
    readonly property color accentInk: "#ffffff"
    readonly property color accentSoft: Qt.rgba(1, 0.42, 0.29, 0.2)
    readonly property color accentPale: "#ffc4b7"
    readonly property color lit: "#6b4540"
    readonly property real drawerLean: 0.23
    function lean(c, k) { return Qt.tint(c, Qt.rgba(accent.r, accent.g, accent.b, drawerLean * Math.max(0, Math.min(1, k)))) }
    function drawer(k) { return lean(stage, k) }
    readonly property color tileTop: lean(cardTop, 1)
    readonly property color tileBottom: lean(cardBottom, 1)
    readonly property color tileDim: Qt.tint(textDim, Qt.rgba(text.r, text.g, text.b, 0.55))
    readonly property color good: "#4ade80"
    readonly property color warn: "#f59e0b"
    readonly property color bad: "#ef4444"
    readonly property color shadow: "#e6000000"
    readonly property color shadowSoft: "#b3000000"
    readonly property var radius: ({ card: 20, island: 30, well: 12, key: 14 })
    readonly property var space: ({ pad: 10, gap: 10, margin: 22 })
    readonly property var size: ({ xs: 10, sm: 11, md: 12, lg: 13, xl: 15, d1: 24, d2: 30, d3: 40 })
    readonly property var shadows: ({ card: { y: 4, blur: 16 }, lifted: { y: 10, blur: 26 }, pill: { y: 2, blur: 8 }, key: { y: 3, blur: 9 } })
    readonly property string font: "Inter"
    readonly property string iconFont: "Material Design Icons"
}
