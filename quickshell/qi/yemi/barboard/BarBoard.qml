// YEMI-Shell: the board under the bar's date (owner, 2026-12-29: "Calendar at the top, the notification stacks at the bottom. That's how
// it's gonna be"; docs/BAR.md, step 6; the owner picked the drawing "Big day"). The bell and the date open it. The calendar stays, the
// notifications scroll. BarBoardWindow shows it, BoardModel knows what is in it, barboard.js where everything stands.
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "../barpanel/motion.js" as M
import "barboard.js" as B

Item {
    id: board
    property var model                        // BoardModel
    property bool opened: false
    property bool moving: true
    property real free: 1000
    property bool bare: false                 // the drawer it is in draws the body and the shadow
    property var pull: [0, 0, 0, 0]           // how far each part is behind, from the bottom (drawer.js)
    property bool steady: false               // on screen: from now on a change is an animation
    readonly property bool glides: moving && steady
    readonly property bool needsKeyboard: stacks.typing !== ""
    readonly property var lk: QsSingletons.Look

    // every time it opens: today, all stacks folded
    function begin() { steady = false; day.picked = ""; stacks.fresh(); Qt.callLater(() => steady = true) }
    onOpenedChanged: { if (model) model.live = opened; if (!opened) { stacks.typing = ""; steady = false } }
    Component.onCompleted: { if (model) model.live = opened; if (opened) begin() }

    width: B.WIDTH
    property real grown: B.PAD + day.tall + B.HEAD + stacks.viewed
    height: Math.min(grown, B.TALL, free)      // the spring may not push it past where it may be
    Behavior on grown { enabled: board.glides; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }

    RectangularShadow { visible: !board.bare; anchors.fill: parent; radius: B.RADIUS; offset.y: 18; blur: 40; color: "#73000000" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: stacks.typing = "" }      // not a press outside; it ends typing
    ClippingRectangle {
        anchors.fill: parent; radius: B.RADIUS; color: board.bare ? "transparent" : board.lk.drawer(1)
        DayCard {
            id: day
            x: B.PAD; y: B.PAD + board.pull[2]
            today: board.model ? board.model.today : "2026-01-01"; events: board.model ? board.model.events : []
            glides: board.glides; moving: board.moving
            onPressed: stacks.typing = ""
        }
        Item {
            x: B.PAD; y: B.PAD + day.height + 11 + board.pull[1]; width: B.INNER; height: B.HEAD_ROW
            Panel.Word { id: title; x: 6; anchors.verticalCenter: parent.verticalCenter; text: "Notifications"; size: 15 }
            Rectangle {
                visible: stacks.total > 0; anchors.verticalCenter: parent.verticalCenter
                x: title.x + title.implicitWidth + 8; width: Math.max(22, count.implicitWidth + 14); height: 20; radius: 10; color: board.lk.pill
                Panel.Word { id: count; objectName: "boardCount"; anchors.centerIn: parent; text: stacks.total; size: 12 }
            }
            Key { objectName: "boardClearAll"; visible: stacks.total > 0; anchors.right: parent.right; name: "Clear all"; moving: board.moving
                  onTapped: { stacks.typing = ""; board.model.clearAll() } }
        }
        Stacks {
            id: stacks
            objectName: "boardStacks"
            x: B.PAD; y: B.PAD + day.height + B.HEAD; width: B.INNER
            model: board.model; glides: board.glides; moving: board.moving
            viewed: B.view(tall, day.tall, board.free)
        }
    }
}
