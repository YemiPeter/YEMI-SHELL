// YEMI-Shell: the notifications on the board (docs/BAR.md, step 6): a stack of cards for each app. A press on a stack spreads it
// downwards into its cards, a press on its name folds it; one at a time. Where each card stands: barboard.js arrange(). Only the
// cards that can be seen are there (needed()); each keeps its own place in `row` while the others come and go, so a reply that
// is being typed stays, and a card that goes has time to slide out.
import QtQuick
import "../../../singletons" as QsSingletons
import "../bar/bell.js" as Bell
import "../barpanel" as Panel
import "../barpanel/motion.js" as M
import QtQuick.Shapes
import "barboard.js" as B

Item {
    id: s
    property var model
    property bool moving: true
    property bool glides: true
    property real viewed: 0                   // how high the part is that shows
    property string spread: ""                // the app whose stack is spread
    property string typing: ""                // the card whose reply is being typed
    readonly property var stacks: model ? model.stacks : []
    readonly property int total: model ? model.total : 0
    property var plan: B.arrange([], "", () => 1)
    property string named: ""                 // the name above a spread stack stays while it fades
    property real nameAt: 0
    readonly property real tall: plan.height
    readonly property var lk: QsSingletons.Look

    function fresh() { spread = ""; typing = ""; flow.contentY = 0; tidy.stop(); row.clear(); settle() }
    onStacksChanged: settle()
    Text { id: ruler; visible: false; width: B.INNER - 71; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; font.family: QsSingletons.Look.font; font.pixelSize: 13 }
    property var measured: ({})
    function lines(c) { if (measured[c.body] === undefined) { ruler.text = c.body; measured[c.body] = ruler.lineCount } return measured[c.body] }
    function settle() {
        if (spread !== "" && !stacks.some(x => x.app === spread)) spread = "";
        if (typing !== "" && !(model.byKey[typing] && model.byKey[typing].chat)) typing = "";
        if (!stacks.length) measured = {};
        const last = plan.name;
        plan = B.arrange(stacks, spread, lines);
        // the spread stack moved in the list, for a message came or went: it stays where the eye is, and the new one shows
        if (last && plan.name && last.app === plan.name.app && last.y !== plan.name.y) scroll(Math.max(0, (roll.running ? roll.to : flow.contentY) + plan.name.y - last.y));
        if (plan.name) { named = plan.name.app; nameAt = plan.name.y }
        const keys = B.needed(stacks, spread), here = {};
        for (let i = 0; i < row.count; i++) here[row.get(i).key] = true;
        for (const k of keys) if (!here[k]) row.append({ key: k });
        if (row.count > keys.length) { if (glides) tidy.restart(); else sweep() }
        const most = Math.max(0, plan.height - viewed);
        if ((roll.running ? roll.to : flow.contentY) > most) scroll(most);
    }
    function sweep() { const keep = B.needed(stacks, spread); for (let i = row.count - 1; i >= 0; i--) if (!keep.includes(row.get(i).key)) row.remove(i) }
    function scroll(y) { roll.stop(); if (!glides) flow.contentY = y; else { roll.to = y; roll.start() } }
    function open(app) { typing = ""; spread = app; settle(); if (plan.name) scroll(B.scrollTo(plan.name.y, plan.height, viewed)) }
    function fold() { typing = ""; spread = ""; settle(); scroll(Math.max(0, Math.min(flow.contentY, plan.height - viewed))) }

    height: viewed
    Behavior on height { enabled: s.glides; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    ListModel { id: row }
    Timer { id: tidy; interval: B.LEAVE_MS; onTriggered: s.sweep() }
    NumberAnimation { id: roll; target: flow; property: "contentY"; duration: 420; easing.type: Easing.OutCubic }

    readonly property bool rolls: plan.height > viewed + 1
    Item {                                    // cut outside the cards' shadows
    x: -B.PAD; width: parent.width + 2 * B.PAD; height: parent.height + (s.rolls ? 0 : B.PAD); clip: true
    Flickable {
        id: flow
        objectName: "boardFlow"
        x: B.PAD; width: s.width; height: s.height; contentHeight: s.plan.height; boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > s.viewed
        onMovementStarted: roll.stop()

        Panel.Plate {                         // nothing
            objectName: "boardNone"
            width: B.INNER; height: B.NONE; radius: 22
            opacity: s.stacks.length ? 0 : 1; visible: opacity > 0
            Behavior on opacity { enabled: s.glides; NumberAnimation { duration: 300 } }
            Column {
                anchors.centerIn: parent; spacing: 4
                Item { anchors.horizontalCenter: parent.horizontalCenter; width: 28; height: 34
                    Shape { width: 24; height: 24; preferredRendererType: Shape.CurveRenderer; transform: Scale { xScale: 28 / 24; yScale: 28 / 24 }
                        ShapePath { strokeWidth: -1; fillColor: s.lk.accentPale; PathSvg { path: Bell.BODY } } ShapePath { strokeWidth: -1; fillColor: s.lk.accentPale; PathSvg { path: Bell.CLAPPER } } } }
                Panel.Word { anchors.horizontalCenter: parent.horizontalCenter; text: "No notifications" }
                Panel.Word { objectName: "boardNoneLine"; anchors.horizontalCenter: parent.horizontalCenter; size: 13; strong: false; text: s.model && s.model.quiet ? "Do not disturb is on" : "You're all caught up" }
            }
        }
        Item {                                // the spread stack's name: folds it
            y: s.nameAt; width: B.INNER; height: 28
            opacity: s.plan.name ? 1 : 0; visible: opacity > 0; enabled: !!s.plan.name
            Behavior on opacity { enabled: s.glides; NumberAnimation { duration: 240 } }
            Behavior on y { enabled: s.glides && !!s.plan.name; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
            Panel.Tap {
                objectName: "boardFold"
                width: Math.min(parent.width - clear.width - 8, who.implicitWidth + 34); height: 28; moving: s.moving; label: "Fold " + s.named; onTapped: s.fold()
                Panel.Word { id: who; objectName: "boardName"; x: 6; width: Math.min(implicitWidth, parent.width - 30); anchors.verticalCenter: parent.verticalCenter; text: s.named }
                Panel.Icon { x: who.x + who.width + 6; anchors.verticalCenter: parent.verticalCenter; name: "fold"; size: 15; line: 2.4; color: s.lk.text }
            }
            Key { id: clear; objectName: "boardClearApp"; anchors.right: parent.right; name: s.named.length > 14 ? "Clear" : "Clear " + s.named; label: "Clear " + s.named; moving: s.moving; onTapped: { s.typing = ""; s.model.clearApp(s.named) } }
        }
        Repeater {
            model: row
            StackCard {
                required property string key
                objectName: "card-" + key
                board: s; model: s.model
                card: s.model ? s.model.byKey[key] ?? null : null
                place: s.plan.at[key] ?? null
                glides: s.glides; moving: s.moving
            }
        }
    }
    }
    Rectangle {                               // there is more below
        x: -B.PAD; width: parent.width + 2 * B.PAD; height: 26; anchors.bottom: parent.bottom; visible: s.plan.height - flow.contentY > s.viewed + 1
        gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(s.lk.drawer(1), 0) } GradientStop { position: 1; color: s.lk.drawer(1) } }
    }
}
