// YEMI-Shell: the bar's controls panel (owner, 2026-12-28; docs/BAR.md): the controls (moving buttons, or the simple ones), and
// the card of each. A card grows out of the button that was pressed and goes back the same way. Everything that moves in it
// reads one clock, `t`, which runs only while the panel is open and movement is allowed (`moving`). BarPanelWindow shows it, in a drawer.
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "barpanel.js" as P
import "motion.js" as M
import "cards" as Cards

Item {
    id: panel
    property var model                        // BarModel
    property bool opened: true
    property bool moving: true
    property bool bare: false                 // the drawer it is in draws the body and the shadow, and brings the buttons in
    property var pull: [0, 0, 0, 0]           // how far each row is behind, from the bottom (drawer.js)
    property bool fresh: true                 // it just opened: the drawer brings the first page
    property real free: 1000                  // the room below the bar (PopWindow)
    property bool animated: QsSingletons.Flags.barControlsAnimated !== false
    property string page: ""                  // "" the controls, or a button's key: its card
    property real slide: 0                    // where the parts of the next page come from
    property real fromX: P.INNER / 2          // the spot the last card grew from
    property real fromY: 0
    property bool steady: false               // on screen: from now on a new height is an animation
    readonly property real t: clock.elapsedTime
    readonly property var lk: QsSingletons.Look
    readonly property bool needsKeyboard: !!loader.item && loader.item.needsKeyboard === true
    readonly property var button: P.button(page)
    readonly property var cards: ({ wifi: wifi, bluetooth: bluetooth, display: display, volume: volume, awake: awake, quiet: quiet, battery: battery, power: power })

    function start(card) { steady = false; fresh = true; slide = 0; page = P.button(card) ? card : ""; Qt.callLater(() => steady = true) }
    function begin() { start(card) }          // it opens, or it is asked for another card while it still closes
    function open(key, x, y) {
        if (!P.button(key)) return;
        slide = animated ? 0 : 26; fromX = x; fromY = y; page = key; fresh = false;
        if (animated && moving) zoom(0.42);
    }
    function back() { slide = animated ? 0 : -26; fresh = false; page = ""; if (animated && moving) zoom(1.3) }
    function zoom(from) { zoomer.stop(); stage.size = from; zoomer.start() }

    width: P.WIDTH
    height: stage.height + 2 * P.PAD
    Behavior on height { enabled: panel.moving && panel.steady; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    property string card: ""                  // the card it opens on, "" the controls
    onOpenedChanged: if (opened) start(card)
    Component.onCompleted: start(card)
    FrameAnimation { id: clock; running: panel.opened && panel.moving }

    RectangularShadow { visible: !panel.bare; anchors.fill: parent; radius: P.RADIUS; offset.y: 18; blur: 40; color: "#73000000" }
    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }       // a press between two buttons is not a press outside
    ClippingRectangle {
        anchors.fill: parent; radius: P.RADIUS; color: panel.bare ? "transparent" : panel.lk.drawer(1)
        Item {
            id: stage
            property real size: 1
            x: P.PAD; y: P.PAD; width: P.INNER; height: rows.height
            transform: Scale { origin.x: panel.fromX; origin.y: panel.fromY; xScale: stage.size; yScale: stage.size }
            ParallelAnimation {
                id: zoomer
                NumberAnimation { target: stage; property: "size"; to: 1; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.ZOOM }
                NumberAnimation { target: stage; property: "opacity"; from: 0; to: 1; duration: 260; easing.type: Easing.OutCubic }
                onStopped: { stage.size = 1; stage.opacity = 1 }
            }
            Column {
                id: rows
                width: P.INNER; spacing: P.GAP
                CardHead {
                    objectName: "cardHead"
                    visible: panel.page !== ""; moving: panel.moving
                    title: panel.button ? panel.button.card : ""; switches: !!panel.button && panel.button.toggle
                    on: !!panel.model && panel.model.on[panel.page] === true
                    onBack: panel.back()
                    onSwitched: panel.model.flip(panel.page)
                }
                Loader {
                    id: loader
                    active: panel.opened && !!panel.model
                    sourceComponent: panel.page === "" ? (panel.animated ? live : simple)
                        : (panel.page === "wifi" && !panel.model.wifiOn) || (panel.page === "bluetooth" && !panel.model.btOn) ? off : panel.cards[panel.page]
                }
            }
        }
    }
    Component { id: live; LivePage { model: panel.model; t: panel.t; moving: panel.moving; rises: !(panel.bare && panel.fresh); pull: panel.pull; onOpen: (key, x, y) => panel.open(key, x, y); onSettings: panel.model.openSettings("") } }
    Component { id: simple; SimplePage { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide; onOpen: (key, x, y) => panel.open(key, x, y); onSettings: panel.model.openSettings("") } }
    Component { id: wifi; Cards.WifiCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: bluetooth; Cards.BluetoothCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: display; Cards.DisplayCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: volume; Cards.VolumeCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: awake; Cards.AwakeCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: quiet; Cards.QuietCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: battery; Cards.BatteryCard { model: panel.model; t: panel.t; moving: panel.moving; from: panel.slide } }
    Component { id: power; Cards.PowerCard { model: panel.model; moving: panel.moving; from: panel.slide } }
    Component {
        id: off
        Part { width: P.INNER; from: panel.slide; moving: panel.moving
            Plate { width: P.INNER; height: words.height + 44
                Word { id: words; objectName: "offText"; x: 18; y: 22; width: parent.width - 36; wrapMode: Text.Wrap; strong: false; lineHeight: 1.2
                       text: panel.page === "wifi" ? "Wi-Fi is off. Turn it on to see networks near you." : "Bluetooth is off. Turn it on to see your devices." } } }
    }
}
