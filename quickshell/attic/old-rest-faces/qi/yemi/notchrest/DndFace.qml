// YEMI-Shell: Do Not Disturb on, on the resting island (owner, 2026-12-26: "3, 4, 5, 6"; notchrest.js DNDS): sky
// (default: the clock under a moon, a yellow light for each notification held back; DndBack paints the sky), button (the
// name or how many wait, and Turn off), switch (a switch with the moon in its knob) or bell (the clock and a sleeping
// bell, the held ones stacked behind it). The window asks hitsOff() on a press, so turning it off never opens the island.
import QtQuick
import QtQuick.Shapes
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: df
    property string look: "sky"
    property int held: 0
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normDnd(look)
    readonly property var p: R.parts(now)
    readonly property Item key: face === "button" ? offKey : face === "switch" ? knobTrack : null
    function hitsOff(pt) {
        if (!df.visible || !df.key) return false;
        var q = df.key.mapFromItem(null, pt.x, pt.y);
        return q.x >= -4 && q.y >= -8 && q.x <= df.key.width + 4 && q.y <= df.key.height + 8;
    }
    implicitWidth: face === "sky" ? (df.showTime ? clock.implicitWidth : 0) + 2 * R.SKY_SIDE * k : row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * df.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
    component Clock: Row { spacing: 1; height: df.h
        readonly property bool sky: df.face === "sky"
        T { text: df.p.h; font.pixelSize: 17 * df.k; font.weight: Font.Bold }
        T { text: ":"; font.pixelSize: 17 * df.k; font.weight: Font.Bold; color: parent.sky ? "#f0f0f2" : df.accent }
        T { text: df.p.m; font.pixelSize: 17 * df.k; font.weight: Font.Medium; color: parent.sky ? "#d0cdea" : "#a8aaa8" } }
    // a crescent drawn as one shape, so nothing dark shows beside it
    component Moon: Shape { id: mo
        property real s: 22
        property color ink: "#b197fc"
        readonly property real u: s * df.k / 24
        width: s * df.k; height: width; anchors.verticalCenter: parent.verticalCenter; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; fillColor: mo.ink; startX: 13 * mo.u; startY: 1 * mo.u
            PathArc { x: 23 * mo.u; y: 15 * mo.u; radiusX: 11.5 * mo.u; radiusY: 11.5 * mo.u; useLargeArc: true; direction: PathArc.Counterclockwise }
            PathArc { x: 13 * mo.u; y: 1 * mo.u; radiusX: 10 * mo.u; radiusY: 10 * mo.u; direction: PathArc.Clockwise } } }

    // sky: the lights, the clock in the middle, the moon
    Item { objectName: "dndSky"; visible: df.face === "sky"; anchors.fill: parent
        Row { objectName: "dndLights"; x: 2 * df.k; height: parent.height; spacing: 4 * df.k
            Repeater { model: R.lights(df.held)
                Rectangle { width: 7 * df.k; height: width; radius: width / 2; color: "#ffe066"; anchors.verticalCenter: parent.verticalCenter
                    Rectangle { anchors.centerIn: parent; width: 13 * df.k; height: width; radius: width / 2; color: "#30ffe066" } } } }
        Clock { id: clock; visible: df.showTime; anchors.horizontalCenter: parent.horizontalCenter }
        Moon { s: 24; ink: "#fff3bf"; anchors.right: parent.right; anchors.rightMargin: 4 * df.k } }

    Row {
        id: row
        objectName: "dndFace-" + df.face
        visible: df.face !== "sky"
        anchors.centerIn: parent
        height: parent.height
        spacing: 9 * df.k

        Moon { visible: df.face === "button"; s: 20 }
        T { objectName: "dndText"; visible: df.face === "button" || df.face === "switch"; text: R.dndText(df.held, df.face === "switch"); font.pixelSize: (df.face === "switch" ? 15 : 14) * df.k }
        Rectangle { id: offKey; objectName: "dndOff"; visible: df.face === "button"; anchors.verticalCenter: parent.verticalCenter
            height: 26 * df.k; radius: height / 2; width: offText.implicitWidth + 24 * df.k
            gradient: Gradient { GradientStop { position: 0; color: oh.hovered ? "#9775fa" : "#845ef7" } GradientStop { position: 1; color: oh.hovered ? "#7048e8" : "#5f3dc4" } }
            HoverHandler { id: oh; cursorShape: Qt.PointingHandCursor }
            T { id: offText; anchors.horizontalCenter: parent.horizontalCenter; text: "Turn off"; font.pixelSize: 13 * df.k; font.weight: Font.Bold; color: "white" } }
        Rectangle { id: knobTrack; objectName: "dndSwitch"; visible: df.face === "switch"; anchors.verticalCenter: parent.verticalCenter
            width: 50 * df.k; height: 26 * df.k; radius: height / 2
            gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: "#5f3dc4" } GradientStop { position: 1; color: "#9775fa" } }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            Repeater { model: [[6, 7, 2, 0.8], [12, 16, 2, 0.6], [18, 7, 1.5, 0.7]]
                Rectangle { required property var modelData; x: modelData[0] * df.k; y: modelData[1] * df.k; width: modelData[2] * df.k; height: width; radius: width / 2; color: "white"; opacity: modelData[3] } }
            Rectangle { x: parent.width - width - 2 * df.k; y: 2 * df.k; width: 22 * df.k; height: width; radius: width / 2; color: "white"
                Text { anchors.centerIn: parent; text: "\u{f0594}"; font.family: ST.ICON_FONT; font.pixelSize: 14 * df.k; color: "#5f3dc4" } } }

        // bell: the clock, the bell, the held ones peeking out behind it
        Clock { visible: df.showTime && (df.face === "bell") }
        Item { id: bell; objectName: "dndBell"; visible: df.face === "bell"; anchors.verticalCenter: parent.verticalCenter
            readonly property int behind: Math.min(3, df.held)
            width: (26 + behind * 6) * df.k; height: 26 * df.k
            Repeater { model: bell.behind
                Rectangle { required property int index; readonly property int back: bell.behind - index
                    x: back * 6 * df.k; y: (1 + back) * df.k; width: 26 * df.k; height: (24 - back * 2) * df.k; radius: 7 * df.k
                    color: ["#b197fc", "#7950f2", "#5f3dc4"][back - 1]; border.width: 1; border.color: "#60000000" } }
            Rectangle { width: 26 * df.k; height: width; radius: 8 * df.k; border.width: 1; border.color: "#60000000"
                gradient: Gradient { GradientStop { position: 0; color: "#495057" } GradientStop { position: 1; color: "#2b2d35" } }
                Text { anchors.centerIn: parent; text: "\u{f00a0}"; font.family: ST.ICON_FONT; font.pixelSize: 16 * df.k; color: "#d0bfff" } } }
        T { objectName: "dndCount"; visible: df.face === "bell" && df.held > 0; text: df.held > 99 ? "99+" : df.held; color: "#d0bfff" }
    }
}
