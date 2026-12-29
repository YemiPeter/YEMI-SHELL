// YEMI-Shell: the calendar on top of the board (docs/BAR.md, step 6; the owner's pick "Big day"): the picked day as a big date, its month
// beside it, and its events below. The picked day decides the month, so they always belong together; the arrows go to the 1st of
// the next or last month (today in this one) and never move. Dots: the colours of a day's events.
import QtQuick
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "../barpanel/motion.js" as M
import "barboard.js" as B

Item {
    id: card
    property string today: "2026-01-01"
    property var events: []
    property bool moving: true
    property bool glides: true
    property string picked: ""                // "": today
    readonly property string iso: picked || today
    readonly property var days: B.days(iso, today)
    readonly property var dots: B.dots(events, days.map(d => d.iso))
    readonly property var list: B.events(events, iso)
    readonly property real tall: B.cardHeight(days.length, list.length)
    readonly property var lk: QsSingletons.Look
    signal pressed()

    function pick(to) {
        pressed();
        if (to === iso) return;
        const by = to < iso ? -1 : 1, turned = to.slice(0, 7) !== iso.slice(0, 7);
        picked = to === today ? "" : to;
        flow.contentY = 0;
        if (!glides) return;
        if (turned) { slide.stop(); grid.from = 30 * by; slide.start() }
        change.restart();
    }
    width: B.INNER; height: tall
    Behavior on height { enabled: card.glides; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    property real fresh: 1                    // the big date and the events come in, 0..1
    NumberAnimation { id: change; target: card; property: "fresh"; from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic }
    onMovingChanged: if (!moving) { change.stop(); slide.stop(); fresh = 1; grid.shown = 1 }

    Panel.Plate { anchors.fill: parent; radius: 22 }
    Item {
        x: 12; y: 12; width: parent.width - 24; height: B.bodyHeight(card.days.length)
        Panel.Word { objectName: "boardWeekday"; x: 6; y: 2; text: B.weekday(card.iso); size: 13; color: card.lk.accentPale }
        Panel.Word {
            objectName: "boardBig"
            x: 3; y: 18 + 8 * (1 - card.fresh); opacity: card.fresh
            text: +card.iso.slice(8, 10); size: 62; font.weight: Font.Bold; font.letterSpacing: -3; lineHeight: 64; lineHeightMode: Text.FixedHeight
        }
        Row { x: 6; y: 84; spacing: 4
            Panel.Word { objectName: "boardMonth"; text: B.shortMonth(card.iso); size: 13 }
            Panel.Word { text: card.iso.slice(0, 4); size: 13; strong: false; color: card.lk.textSoft } }
        Key { objectName: "boardToday"; visible: card.picked !== ""; x: 6; y: 108; width: 66; name: "Today"; moving: card.moving; onTapped: card.pick(card.today) }
        Key { objectName: "boardPrev"; x: 6; y: 140; icon: "back"; tall: 30; label: "Month before"; moving: card.moving; onTapped: card.pick(B.turn(card.iso, card.today, -1)) }
        Key { objectName: "boardNext"; x: 42; y: 140; icon: "next"; tall: 30; label: "Next month"; moving: card.moving; onTapped: card.pick(B.turn(card.iso, card.today, 1)) }
        Item {
            id: grid
            property real from: 0
            property real shown: 1
            NumberAnimation { id: slide; target: grid; property: "shown"; from: 0; to: 1; duration: 340; easing.type: Easing.BezierSpline; easing.bezierCurve: M.IN }
            x: parent.width - 7 * B.CELL; width: 7 * B.CELL; height: parent.height
            Repeater { model: ["M", "T", "W", "T", "F", "S", "S"]
                Panel.Word { required property string modelData; required property int index; x: index * B.CELL; width: B.CELL; horizontalAlignment: Text.AlignHCenter; text: modelData; size: 11; color: card.lk.tileDim } }
            Item {
                x: grid.from * (1 - grid.shown); y: B.LETTERS; opacity: Math.max(0, Math.min(1, grid.shown))
                Repeater {
                    model: 42                 // the same buttons for every month, so a press never loses the one it is on
                    Panel.Tap {
                        id: cell
                        required property int index
                        readonly property var day: card.days[index] ?? null
                        readonly property var spots: day ? card.dots[day.iso] ?? [] : []
                        readonly property bool on: !!day && day.iso === card.iso
                        readonly property bool now: !!day && day.isToday
                        readonly property color ink: now ? card.lk.accentInk : on ? card.lk.text : !day || !day.inMonth ? card.lk.tileDim : day.weekend ? card.lk.textSoft : card.lk.text
                        objectName: day ? "day-" + day.iso : ""
                        visible: !!day
                        x: index % 7 * B.CELL; y: Math.floor(index / 7) * B.CELL; width: B.CELL - 1; height: B.CELL - 2; corner: 10
                        moving: card.moving; checked: on
                        label: day ? (now ? "Today, " : "") + B.dayWords(day.iso, spots.length) : ""
                        onTapped: card.pick(day.iso)
                        Rectangle { anchors.fill: parent; radius: 10; color: cell.now ? card.lk.accent : cell.on ? card.lk.pill : card.lk.pillHover; opacity: cell.now || cell.on ? 1 : cell.hovered ? 0.7 : 0 }
                        Panel.Word { anchors.horizontalCenter: parent.horizontalCenter; y: 4; text: cell.day ? cell.day.day : ""; size: 13; strong: cell.now || cell.on; color: cell.ink }
                        Row { anchors.horizontalCenter: parent.horizontalCenter; y: 21; spacing: 2
                            Repeater { model: cell.spots; Rectangle { required property var modelData; width: 4; height: 4; radius: 2; color: cell.now ? card.lk.accentInk : modelData } } }
                    }
                }
            }
        }
    }
    Panel.Word { objectName: "boardLine"; x: 18; y: 12 + B.bodyHeight(card.days.length) + 8; width: parent.width - 36; text: B.dayLine(card.iso, card.today, card.list.length); size: 12; color: card.lk.tileDim }
    Flickable {
        id: flow
        objectName: "boardEvents"
        x: 18; y: 12 + B.bodyHeight(card.days.length) + 28; width: parent.width - 36; height: B.eventsHeight(card.list.length); clip: true
        contentHeight: Math.max(1, card.list.length) * B.EVENT; boundsBehavior: Flickable.StopAtBounds; interactive: contentHeight > height
        opacity: card.fresh
        Panel.Word { objectName: "boardFree"; visible: card.list.length === 0; height: B.EVENT; verticalAlignment: Text.AlignVCenter; text: "Nothing planned"; strong: false }
        Repeater {
            model: card.list
            Item {
                required property var modelData
                required property int index
                y: index * B.EVENT; width: flow.width; height: B.EVENT
                Rectangle { y: 7; width: 4; height: 18; radius: 2; color: parent.modelData.colour }
                Panel.Word { objectName: "boardEvent"; x: 14; width: parent.width - when.implicitWidth - 24; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.title; font.weight: Font.Medium }
                Panel.Word { id: when; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData.when; size: 12; strong: false }
            }
        }
    }
    Rectangle {                               // there is more below
        x: 12; width: parent.width - 24; height: 18; y: flow.y + flow.height - height; visible: flow.contentHeight - flow.contentY > flow.height + 1
        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(card.lk.tileBottom, 0) } GradientStop { position: 1; color: card.lk.tileBottom } }
    }
}
