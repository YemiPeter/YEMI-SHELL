// YEMI-Shell: the Live activities page's layout C, "hero" (owner, 2026-12-25): one big card (LiveHero) for the
// activity that matters most (the most urgent, or the one you tapped), the others as small lifted cards beside
// it; tap a small card and the big card switches to it.
import QtQuick
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchlive.js" as L
import "../../../singletons" as QsSingletons

Item {
    id: look
    objectName: "liveHeroLook"
    property var page: null
    readonly property real u: page ? page.u : 1
    property string chosen: ""
    readonly property string bigId: page ? L.pick(page.list, chosen) : ""
    // the big card fades in as it switches
    onBigIdChanged: switchFade.restart()
    NumberAnimation { id: switchFade; target: hero; property: "opacity"; from: 0.25; to: 1; duration: 240; easing.type: Easing.OutCubic }
    readonly property var others: page ? page.ids.filter(id => id !== bigId) : []

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * look.u; elide: Text.ElideRight; textFormat: Text.PlainText }

    LiveHero {
        id: hero
        objectName: "liveBig"
        u: look.u
        accent: look.page ? look.page.accent : "white"
        item: look.page ? L.find(look.page.list, look.bigId) : null
        visible: look.bigId !== ""
        width: L.HERO_W * look.u; height: parent.height
        onAction: key => look.page.act(item, key)
    }
    Flickable {
        x: (L.HERO_W + L.GAP) * look.u - 6 * look.u
        y: -6 * look.u
        width: parent.width - x + 6 * look.u; height: parent.height + 12 * look.u
        contentHeight: chips.height + 12 * look.u
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Grid {
            id: chips
            x: 6 * look.u; y: 6 * look.u
            columns: 2; spacing: L.GAP * look.u
            readonly property real chipW: (look.width - (L.HERO_W + L.GAP) * look.u - L.GAP * look.u) / 2
            Repeater {
                model: look.others
                NW.LiftCard {
                    id: chip
                    required property string modelData
                    readonly property var a: look.page ? L.find(look.page.list, modelData) : null
                    objectName: "liveChip-" + modelData
                    u: look.u
                    width: chips.chipW; height: L.CHIP_H * look.u
                    LiveBadge { x: 10 * look.u; y: 10 * look.u; glyph: chip.a ? chip.a.glyph : ""; tint: chip.a ? chip.a.tint : "white"; s: 26; u: look.u }
                    Column {
                        x: 44 * look.u; y: 9 * look.u; width: parent.width - x - 10 * look.u; spacing: 1
                        T { width: parent.width; text: chip.a ? chip.a.title : ""; color: ST.C.textDim; font.pixelSize: ST.T.sm * look.u }
                        T { width: parent.width; text: chip.a ? chip.a.big : ""; font.pixelSize: ST.T.xl * look.u; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                            color: chip.a && chip.a.kind === "rec" ? ST.C.bad : ST.C.text }
                    }
                    Item {
                        visible: !!chip.a && chip.a.progress >= 0
                        x: 10 * look.u; width: parent.width - 20 * look.u; height: 4 * look.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 8 * look.u
                        Rectangle { anchors.fill: parent; radius: height / 2; color: QsSingletons.IslandTint.track }
                        Rectangle { width: parent.width * (chip.a ? Math.max(0, chip.a.progress) : 0); height: parent.height; radius: height / 2; color: chip.a ? chip.a.tint : "white" }
                    }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: look.chosen = chip.modelData }
                    Accessible.role: Accessible.Button; Accessible.name: "Show " + (a ? a.title : "")
                }
            }
        }
    }
}
