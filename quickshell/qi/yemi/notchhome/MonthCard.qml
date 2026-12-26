// YEMI-Shell: the Calendar card's month card (owner, 2026-12-25: "use four of them so I can change them
// when I want"). Four looks on the same lifted card, picked with the look button in its header and kept in
// Flags.islandCalendarLook (notchhome.js CAL_LOOKS):
//   clean   a Monday-first month: week numbers, quiet weekends, this week softly marked, event dots;
//   busy    each day a tile filled by how many events it has;
//   weeks   the month as weeks: the picked (or this) week open with its days, the others folded;
//   agenda  the next seven days as a timeline with their events.
// A tap on a day picks it for the date and plan cards beside it (home.pickedDay), as before. The card
// itself (LiftCard) is drawn by NotchHome behind this; `home` is NotchHome.
import QtQuick
import "../../../singletons" as QsSingletons
import "notchhome.js" as NH
import "../islandstyle.js" as ST

Item {
    id: card
    objectName: "notchMonthCard"
    property var home: null
    property real u: 1
    function px(v) { return NH.px(v, card.u) }

    readonly property string look: NH.normLook(QsSingletons.Flags.islandCalendarLook)
    readonly property var rows: home ? NH.mondayRows(home.viewYear, home.viewMonth, home.todayIso) : []
    readonly property var isos: rows.reduce(function (a, r) { return a.concat(r.days.map(function (d) { return d.iso })) }, [])
    readonly property var counts: home ? NH.dayCounts(home.allEvents, isos) : ({})
    readonly property var weeks: NH.monthWeeks(rows, counts)
    readonly property int openIdx: NH.openWeek(weeks, home ? home.pickedDay : "", home ? home.todayIso : "")
    readonly property int monthEvents: rows.reduce(function (n, r) {
        return n + r.days.reduce(function (m, d) { return m + (d.inMonth ? (card.counts[d.iso] || 0) : 0) }, 0) }, 0)
    readonly property var agenda: home ? NH.agendaDays(home.allEvents, home.todayIso, home.todayIso, 7) : []

    function pick(iso, inMonth, dayNum) {
        if (!home) return;
        if (inMonth === false) home.stepMonth(dayNum > 15 ? -1 : 1);
        home.pickedDay = NH.pickDay(home.pickedDay, iso, home.todayIso);
    }
    readonly property color accent: home ? home.accent : "white"
    readonly property string font: home ? home.font : "Inter"

    component Key: Rectangle {
        property string glyph: ""
        property string label: ""
        signal tapped()
        height: card.px(24); width: label !== "" ? keyRow.implicitWidth + card.px(16) : height
        radius: height / 2
        color: keyHover.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
        Row {
            id: keyRow
            anchors.centerIn: parent
            spacing: card.px(5)
            Text { visible: parent.parent.glyph !== ""; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.glyph; color: ST.C.text; font.family: ST.ICON_FONT; font.pixelSize: card.px(14) }
            Text { visible: parent.parent.label !== ""; anchors.verticalCenter: parent.verticalCenter; text: parent.parent.label; color: ST.C.text; font.family: card.font; font.pixelSize: card.px(ST.T.sm); font.weight: Font.DemiBold }
        }
        HoverHandler { id: keyHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: parent.tapped() }
    }
    component Cap: Text { color: ST.C.textDim; font.family: card.font; font.pixelSize: card.px(ST.T.xs); font.weight: Font.DemiBold }

    // ---- header: the month (or "Next 7 days"), a line under it, Today, the arrows, the look button ------
    Item {
        id: header
        width: parent.width; height: card.px(40)
        Column {
            anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter
            Text {
                objectName: "notchMonthCardTitle"
                text: card.look === "agenda" ? "Next 7 days" : NH.MONTHS[home ? home.viewMonth : 0]
                color: "white"; font.family: card.font; font.pixelSize: card.px(ST.T.xl + 2); font.weight: Font.Bold
            }
            Text {
                text: !home ? "" : card.look === "busy" ? (card.monthEvents === 1 ? "1 event this month" : card.monthEvents + " events this month")
                    : card.look === "weeks" ? "Week " + NH.isoWeek(+home.todayIso.slice(0, 4), +home.todayIso.slice(5, 7) - 1, +home.todayIso.slice(8, 10)) + " of " + home.todayIso.slice(0, 4)
                    : card.look === "agenda" ? "From today"
                    : String(home.viewYear)
                color: ST.C.textDim; font.family: card.font; font.pixelSize: card.px(ST.T.xs)
            }
        }
        Row {
            anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            spacing: card.px(6)
            Key { objectName: "notchMonthToday"; visible: card.look !== "agenda"; label: "Today"; onTapped: { home.showThisMonth(); home.pickedDay = "" } }
            Key { objectName: "notchBigPrev"; visible: card.look !== "agenda"; glyph: "\u{f0141}"; onTapped: home.stepMonth(-1) }
            Key { objectName: "notchBigNext"; visible: card.look !== "agenda"; glyph: "\u{f0142}"; onTapped: home.stepMonth(1) }
            // the look button: steps to the next look, shows which one this is
            Key {
                objectName: "notchMonthLook"
                glyph: "\u{f0570}"
                label: NH.CAL_LOOK_NAMES[card.look]
                onTapped: QsSingletons.Flags.islandCalendarLook = NH.nextLook(card.look)
                Accessible.name: "Change the month look"
            }
        }
    }

    Item {
        id: area
        anchors.left: parent.left; anchors.right: parent.right
        anchors.top: header.bottom; anchors.topMargin: card.px(6)
        anchors.bottom: parent.bottom

        // ---- 1 · clean ---------------------------------------------------------------------------------
        Item {
            id: cleanLook
            objectName: "notchLookClean"
            anchors.fill: parent
            visible: card.look === "clean"
            readonly property real weekW: card.px(24)
            readonly property real cellW: (width - weekW) / 7
            readonly property real cellH: (height - card.px(18)) / 6
            Row {
                x: parent.weekW
                Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                    Cap { required property string modelData; required property int index
                          width: parent.parent.cellW; height: card.px(16); horizontalAlignment: Text.AlignHCenter; text: modelData
                          color: index >= 5 ? ST.C.textFaint : ST.C.textDim } }
            }
            Column {
                y: card.px(18)
                Repeater {
                    model: card.rows
                    Item {
                        id: rowItem
                        required property var modelData
                        readonly property bool thisWeek: modelData.days.some(function (d) { return d.isToday })
                        width: area.width; height: parent.parent.cellH
                        Rectangle {   // this week, softly marked
                            visible: rowItem.thisWeek
                            x: parent.parent.parent.weekW; y: card.px(2); width: parent.width - x; height: parent.height - card.px(4)
                            radius: height / 2; color: "#0effffff"
                        }
                        Text {
                            width: parent.parent.parent.weekW; height: parent.height
                            horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                            text: rowItem.modelData.week; color: ST.C.textOff; font.family: card.font; font.pixelSize: card.px(9)
                        }
                        Row {
                            x: parent.parent.parent.weekW
                            Repeater {
                                model: rowItem.modelData.days
                                Item {
                                    required property var modelData
                                    width: cleanLook.cellW; height: rowItem.height
                                    readonly property bool picked: home && modelData.iso === home.pickedDay
                                    Rectangle {
                                        objectName: parent.picked ? "notchPickedDay" : ""
                                        anchors.centerIn: parent
                                        width: Math.min(parent.width, parent.height) - card.px(4); height: width; radius: width / 2
                                        color: parent.modelData.isToday ? card.accent : dayHover.hovered ? QsSingletons.IslandTint.pill : "transparent"
                                        border.width: parent.picked ? card.px(1.5) : 0; border.color: card.accent
                                    }
                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.day
                                        color: parent.modelData.isToday ? ST.C.ink : !parent.modelData.inMonth ? ST.C.textOff
                                             : parent.modelData.weekend ? "#9a9aa1" : ST.C.text
                                        font.family: card.font; font.pixelSize: card.px(ST.T.lg)
                                        font.weight: parent.modelData.isToday ? Font.Bold : Font.Normal
                                    }
                                    Rectangle {
                                        visible: (card.counts[parent.modelData.iso] || 0) > 0 && !parent.modelData.isToday
                                        anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: card.px(2)
                                        width: card.px(4); height: width; radius: width / 2; color: card.accent
                                    }
                                    HoverHandler { id: dayHover; cursorShape: Qt.PointingHandCursor }
                                    TapHandler { onTapped: card.pick(parent.modelData.iso, parent.modelData.inMonth, parent.modelData.day) }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ---- 2 · busy ----------------------------------------------------------------------------------
        Item {
            objectName: "notchLookBusy"
            anchors.fill: parent
            visible: card.look === "busy"
            readonly property real gapX: card.px(6)
            readonly property real cellW: (width - 6 * gapX) / 7
            readonly property real cellH: (height - card.px(18) - 5 * gapX) / 6
            Row {
                spacing: parent.gapX
                Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                    Cap { required property string modelData; width: parent.parent.cellW; height: card.px(16); horizontalAlignment: Text.AlignHCenter; text: modelData } }
            }
            Grid {
                y: card.px(18)
                columns: 7; spacing: parent.gapX
                Repeater {
                    model: card.isos.length
                    Rectangle {
                        required property int index
                        readonly property var d: card.rows[Math.floor(index / 7)].days[index % 7]
                        readonly property int level: d.inMonth ? NH.busyLevel(card.counts[d.iso]) : 0
                        readonly property bool picked: home && d.iso === home.pickedDay
                        objectName: picked ? "notchPickedDay" : ""
                        width: parent.parent.cellW; height: parent.parent.cellH
                        radius: card.px(9)
                        color: !d.inMonth ? "transparent" : level === 0 ? (busyHover.hovered ? QsSingletons.IslandTint.pill : "#12ffffff")
                             : Qt.rgba(card.accent.r, card.accent.g, card.accent.b, [0, 0.35, 0.6, 0.9][level])
                        border.width: d.isToday || picked ? card.px(1.5) : 0
                        border.color: d.isToday ? "white" : card.accent
                        Text {
                            anchors.left: parent.left; anchors.leftMargin: card.px(7)
                            anchors.top: parent.top; anchors.topMargin: card.px(4)
                            text: parent.d.day
                            color: !parent.d.inMonth ? ST.C.textOff : parent.level >= 2 ? ST.C.ink : ST.C.text
                            font.family: card.font; font.pixelSize: card.px(ST.T.sm); font.weight: Font.DemiBold
                        }
                        HoverHandler { id: busyHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: card.pick(parent.d.iso, parent.d.inMonth, parent.d.day) }
                    }
                }
            }
        }

        // ---- 3 · weeks ---------------------------------------------------------------------------------
        Column {
            objectName: "notchLookWeeks"
            anchors.fill: parent
            visible: card.look === "weeks"
            spacing: card.px(5)
            readonly property real foldH: card.px(26)
            readonly property real openH: height - (card.weeks.length - 1) * (foldH + spacing) - spacing
            Repeater {
                model: card.weeks
                Rectangle {
                    id: wk
                    required property var modelData
                    required property int index
                    readonly property bool open: index === card.openIdx
                    width: area.width
                    height: open ? Math.max(card.px(70), parent.openH) : parent.foldH
                    radius: card.px(open ? 12 : 9)
                    color: open ? "#12ffffff" : weekHover.hovered ? QsSingletons.IslandTint.pill : QsSingletons.IslandTint.well
                    border.width: open ? 1 : 0; border.color: "#1fffffff"
                    Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                    // folded: "Week 50   Dec 8 – 14   3 events"
                    Row {
                        visible: !wk.open
                        anchors.left: parent.left; anchors.leftMargin: card.px(12); anchors.verticalCenter: parent.verticalCenter
                        spacing: card.px(12)
                        Text { text: "Week " + wk.modelData.week; color: ST.C.textDim; font.family: card.font; font.pixelSize: card.px(ST.T.sm); font.weight: Font.DemiBold }
                        Text { text: wk.modelData.label; color: ST.C.text; font.family: card.font; font.pixelSize: card.px(ST.T.md) }
                    }
                    Text {
                        visible: !wk.open
                        anchors.right: parent.right; anchors.rightMargin: card.px(12); anchors.verticalCenter: parent.verticalCenter
                        text: wk.modelData.count === 0 ? "" : wk.modelData.count === 1 ? "1 event" : wk.modelData.count + " events"
                        color: ST.C.textDim; font.family: card.font; font.pixelSize: card.px(ST.T.sm)
                    }
                    HoverHandler { id: weekHover; enabled: !wk.open; cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: !wk.open; onTapped: card.pick(wk.modelData.days[0].iso, true, 1) }
                    // open: the title and the seven days with their events
                    Text {
                        visible: wk.open
                        x: card.px(12); y: card.px(8)
                        text: (wk.modelData.isThis ? "This week · " : "Week " + wk.modelData.week + " · ") + wk.modelData.label
                        color: "#e0b44c"; font.family: card.font; font.pixelSize: card.px(ST.T.sm); font.weight: Font.DemiBold
                    }
                    Row {
                        visible: wk.open
                        x: card.px(6); y: card.px(28)
                        Repeater {
                            model: wk.modelData.days
                            Item {
                                required property var modelData
                                required property int index
                                readonly property bool picked: home && modelData.iso === home.pickedDay
                                width: (area.width - card.px(12)) / 7; height: wk.height - card.px(34)
                                Cap { anchors.horizontalCenter: parent.horizontalCenter; text: ["M", "T", "W", "T", "F", "S", "S"][parent.index] }
                                Rectangle {
                                    objectName: parent.picked ? "notchPickedDay" : ""
                                    anchors.horizontalCenter: parent.horizontalCenter; y: card.px(15)
                                    width: card.px(28); height: width; radius: width / 2
                                    color: parent.modelData.isToday ? card.accent : "transparent"
                                    border.width: parent.picked ? card.px(1.5) : 0; border.color: card.accent
                                }
                                Text {
                                    anchors.horizontalCenter: parent.horizontalCenter; y: card.px(15); height: card.px(28)
                                    verticalAlignment: Text.AlignVCenter
                                    text: parent.modelData.day
                                    color: parent.modelData.isToday ? ST.C.ink : parent.modelData.inMonth ? ST.C.text : ST.C.textOff
                                    font.family: card.font; font.pixelSize: card.px(ST.T.xl - 1); font.weight: Font.DemiBold
                                }
                                Row {
                                    anchors.horizontalCenter: parent.horizontalCenter; y: card.px(48)
                                    spacing: card.px(3)
                                    Repeater { model: Math.min(3, card.counts[parent.parent.modelData.iso] || 0)
                                        Rectangle { width: card.px(5); height: width; radius: width / 2; color: card.accent } }
                                }
                                TapHandler { onTapped: card.pick(parent.modelData.iso, parent.modelData.inMonth, parent.modelData.day) }
                            }
                        }
                    }
                }
            }
        }

        // ---- 4 · agenda --------------------------------------------------------------------------------
        Flickable {
            objectName: "notchLookAgenda"
            anchors.fill: parent
            visible: card.look === "agenda"
            clip: true
            contentHeight: agendaCol.height
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: agendaCol
                width: parent.width
                Repeater {
                    model: card.agenda
                    Item {
                        id: ag
                        required property var modelData
                        readonly property bool picked: home && modelData.iso === home.pickedDay
                        width: agendaCol.width
                        height: Math.max(card.px(40), modelData.items.length * card.px(22) + card.px(16))
                        Rectangle { anchors.fill: parent; radius: card.px(10); color: ag.picked ? "#12ffffff" : agHover.hovered ? "#0affffff" : "transparent" }
                        Column {
                            x: card.px(4); y: card.px(6)
                            width: card.px(40)
                            Text { text: ag.modelData.dow; color: ag.modelData.isToday ? "#e0b44c" : ST.C.textDim; font.family: card.font; font.pixelSize: card.px(9); font.weight: Font.Bold }
                            Text { text: ag.modelData.day; color: "white"; font.family: card.font; font.pixelSize: card.px(ST.T.xl + 2); font.weight: Font.Bold }
                        }
                        Rectangle { x: card.px(50); width: 1; height: parent.height; color: "#1affffff" }
                        Column {
                            x: card.px(62); y: card.px(9)
                            width: parent.width - x - card.px(6)
                            spacing: card.px(5)
                            Text { visible: ag.modelData.items.length === 0; text: "Free"; color: ST.C.textFaint; font.family: card.font; font.pixelSize: card.px(ST.T.sm) }
                            Repeater {
                                model: ag.modelData.items
                                Row {
                                    required property var modelData
                                    spacing: card.px(8)
                                    Rectangle { anchors.verticalCenter: parent.verticalCenter; width: card.px(6); height: width; radius: width / 2; color: parent.modelData.colour }
                                    Text { text: parent.modelData.title; color: ST.C.text; font.family: card.font; font.pixelSize: card.px(ST.T.md); font.weight: Font.DemiBold; elide: Text.ElideRight; width: Math.min(implicitWidth, card.px(190)) }
                                    Text { text: parent.modelData.when; color: ST.C.textDim; font.family: card.font; font.pixelSize: card.px(ST.T.sm) }
                                }
                            }
                        }
                        HoverHandler { id: agHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: card.pick(ag.modelData.iso, true, 1) }
                    }
                }
            }
        }
    }
}
