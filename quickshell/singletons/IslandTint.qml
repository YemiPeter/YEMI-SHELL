pragma Singleton
// YEMI-Shell: the island's colours for its material (owner, 2026-12-26; Flags.islandMaterial): "solid", the
// island's own grey, or "dynamic", leaning toward the wallpaper's dominance scheme (Dyn, colors.json), so the
// island follows every wallpaper as the original pill does. Later: transparent and glass. Logic in
// qi/yemi/islandtint.js. Island files read IslandTint.pill, .well, .track, .cardTop... in place of the fixed
// islandstyle.js greys.
import QtQuick
import Quickshell
import "../qi/yemi/islandstyle.js" as ST
import "../qi/yemi/islandtint.js" as IT

Singleton {
    id: root
    readonly property string material: IT.normMaterial(Flags.islandMaterial)
    readonly property bool dynamic: material === "dynamic"
    readonly property var base: ({ island: ST.C.island, islandTop: ST.C.islandTop, pop: "#1c1d21", cardTop: ST.C.cardTop,
                                   cardBottom: ST.C.cardBottom, pill: ST.C.pill, pillHover: ST.C.pillHover, well: ST.C.well, track: ST.C.track })
    readonly property var c: IT.colours(material, base, Dyn.schemeValid ? Dyn.darkScheme : null)
    readonly property color island: c.island
    // The open island is painted plain black (Settings > Material > Solid black; set by the dashboard).
    property bool openBlack: false
    readonly property color ground: openBlack ? "#000000" : c.island   // what the open island's cards lie on: edge fades end in it
    readonly property color islandTop: c.islandTop
    readonly property color pop: c.pop          // the resting island and its pop-ups
    readonly property color cardTop: c.cardTop
    readonly property color cardBottom: c.cardBottom
    readonly property color pill: c.pill
    readonly property color pillHover: c.pillHover
    readonly property color well: c.well
    readonly property color track: c.track
}
