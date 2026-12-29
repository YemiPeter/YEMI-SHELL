pragma Singleton
// YEMI-Shell: the shell's one look (owner, 2026-12-26: "a team, so changing the looks would be easy for everything at
// once"). Every surface reads its colours, corners and shadows here: the island, the Settings window, and the bar
// and desktop as they are reworked. The surfaces come from IslandTint, so the island material (Flags.islandMaterial:
// "solid" grey or "dynamic", leaning to the wallpaper) changes them all together. Later materials (transparent,
// glass) are added here and in qi/yemi/islandtint.js once, not page by page.
//   kind     the material in use ("solid", "dynamic"; later "transparent", "glass")
//   stage    the back of a window or of the island; cards sit on it
//   card*    a lifted card: lit from the top (cardTop) to cardBottom, a soft shadow
//   well     a sunk area inside a card (a row, a field); pill / pillHover: raised pills and keys
//   groove   a dark hole in a card: the empty part of a slider, a field to type in, the inside of a cup
//   track    empty switches, bars and rings; text / textDim / textFaint: three levels of text
//            (textSoft: a second line that lies over a picture)
//   accent   the wallpaper's colour (accentInk: text on it; accentPale: the accent as light; lit: a card in its light, for something that is on);
//            good, warn, bad
//   drawer(k) what the bar's buttons pull out, one piece with its button: the stage leaning to the accent (drawerLean), k 0..1 of the way;
//            tileTop / tileBottom: a lifted card on it, leaning as far, so it is always the lighter one;
//            tileDim: the dim text on it, lighter as the tile is
// Shared parts that read only from here: quickshell/look/ (Card, Choice, Toggle, ...).
import QtQuick
import Quickshell
import "../qi/yemi/islandstyle.js" as ST

Singleton {
    id: root
    readonly property string kind: IslandTint.material
    readonly property bool glass: false        // later: kind === "glass" (see the header)

    // surfaces
    readonly property color stage: IslandTint.island
    readonly property color stageTop: IslandTint.islandTop
    readonly property color cardTop: IslandTint.cardTop
    readonly property color cardBottom: IslandTint.cardBottom
    readonly property color well: IslandTint.well
    readonly property color pill: IslandTint.pill
    readonly property color pillHover: IslandTint.pillHover
    readonly property color track: IslandTint.track
    readonly property color groove: Qt.darker(IslandTint.island, 1.35)
    readonly property color line: "#14ffffff"          // a hairline between rows
    readonly property color rim: "#1effffff"           // the faint light along a card's top edge

    // text
    readonly property color text: ST.C.text
    readonly property color textSoft: Qt.rgba(text.r, text.g, text.b, 0.84)   // a second line over a picture
    readonly property color textDim: ST.C.textDim
    readonly property color textFaint: ST.C.textFaint
    readonly property color ink: ST.C.ink

    // colour
    readonly property color accent: Dyn.schemeValid ? Dyn.primary : "#ff6b4a"
    readonly property color accentInk: accent.hslLightness > 0.62 ? "#111111" : "#ffffff"
    readonly property color accentSoft: Qt.rgba(accent.r, accent.g, accent.b, 0.2)
    readonly property color accentPale: Qt.tint(accent, "#99ffffff")           // the accent as light: a glow, a spark, a splash
    readonly property color lit: Qt.tint(cardTop, Qt.rgba(accent.r, accent.g, accent.b, 0.3))   // a card with something on
    readonly property real drawerLean: 0.23           // dark enough for light text on any accent
    function lean(c, k) { return Qt.tint(c, Qt.rgba(accent.r, accent.g, accent.b, drawerLean * Math.max(0, Math.min(1, k)))) }
    function drawer(k) { return lean(stage, k) }
    readonly property color tileTop: lean(cardTop, 1)
    readonly property color tileBottom: lean(cardBottom, 1)
    readonly property color tileDim: Qt.tint(textDim, Qt.rgba(text.r, text.g, text.b, 0.55))
    readonly property color good: ST.C.good
    readonly property color warn: ST.C.warn
    readonly property color bad: ST.C.bad
    readonly property color shadow: ST.C.shadow
    readonly property color shadowSoft: ST.C.shadowSoft

    // shape and type
    readonly property var radius: ST.R                // card, island, well, key
    readonly property var space: ST.S                 // pad, gap, margin
    readonly property var size: ST.T                  // xs .. d3
    readonly property var shadows: ST.SHADOW          // card, lifted, pill, key
    readonly property string font: "Inter"
    readonly property string iconFont: ST.ICON_FONT
}
