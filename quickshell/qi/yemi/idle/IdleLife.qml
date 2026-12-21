// YEMI-Shell: the resting island's "idle life": rolling clock that turns into the date now and
// then, glances (weather, battery), cute eyes that look around, blink and follow the cursor, a
// timer ring and a charging bar. Drawn inside the island's resting pill by its host:
// rosa's island (qi/rosa/overlays/IslandWindow.qml, patched by tools/qi-yemi.py) and the island
// style (modules/island). The host sizes its pill to `wantWidth` while `shown`.
// When to show what: idlelife.js (tests/js/idle-life.test.js).
import QtQuick
import QtQuick.Shapes
import "idlelife.js" as L

Item {
    id: root

    // ---- from the host
    property bool active: false            // the island is resting (nothing else to show)
    property real pillH: 26
    property color ink: "white"
    property color dim: "#9a9aa0"
    property color accent: "#64d2ff"
    property string fontFamily: "Inter"
    property real textPx: Math.round(root.pillH * 0.52)   // the time and date size (rosa: 16, like the pill bar)
    property real minWidth: root.pillH * 3.4              // the resting pill is never narrower than this
    property real padX: root.pillH * 1.3                  // room left and right of the time
    property string glyphFamily: "Symbols Nerd Font Mono"
    property var options: ({})             // idlelife.js options (face, dateEveryMin, glance...)
    property var glances: []               // [{key, glyph, text, color}]
    property var timer: null               // {running, leftSec, total} or null
    property bool charging: false
    property int batteryPercent: -1
    property var pointer: null             // {dx, dy} from the island centre, or null
    property real reach: 220               // the eyes follow a cursor closer than this
    property double idleSince: Date.now()

    // ---- to the host
    readonly property bool shown: root.active && root.scene.name !== "" && !(root.scene.name === "clock" && root.options.nativeClock)
    // 0..1, eased: how far the idle life covers the host's own resting content (fade that content by 1 - cover)
    property real cover: root.shown ? 1 : 0
    Behavior on cover { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    readonly property real wantWidth: {
        const n = root.scene.name, h = root.pillH;
        if (n === "eyes") return h * 2.9;
        // a workspace switch keeps the size, like the first island
        if (n === "clock" || n === "date" || n === "workspace") return Math.max(root.minWidth, clockRow.implicitWidth + root.padX);
        if (n === "glance") return glanceRow.implicitWidth + h * 1.1;
        if (n === "timer") return timerRow.implicitWidth + h * 1.1;
        if (n === "charge") return chargeRow.implicitWidth + h * 1.1;
        return h * 3.4;
    }
    // breathing: the host scales its pill by this while resting (1 = still)
    property real breath: 1
    SequentialAnimation on breath {
        running: root.active && root.options.breathe !== false; loops: Animation.Infinite
        NumberAnimation { to: 1.035; duration: 1700; easing.type: Easing.InOutSine }
        NumberAnimation { to: 1.0; duration: 1700; easing.type: Easing.InOutSine }
        onRunningChanged: if (!running) root.breath = 1
    }
    // "surprised" for a moment: the host calls this when something arrives.
    function surprise() { eyes.mood = "surprised"; moodBack.restart(); }

    // ---- scene
    property double now: Date.now()
    property double chargingSince: 0
    onChargingChanged: root.chargingSince = root.charging ? Date.now() : 0
    // the workspace in use (rosa passes it; the island style rolls its own): a change rolls it in
    property var workspace: null
    property double workspaceAt: 0
    property var lastWorkspace: null
    onWorkspaceChanged: {
        if (root.lastWorkspace !== null && root.workspace !== null && root.workspace !== root.lastWorkspace) {
            root.workspaceAt = Date.now(); root.now = Date.now();
        }
        if (root.workspace !== null) root.lastWorkspace = root.workspace;
    }
    Timer { interval: 250; repeat: true; running: root.active; triggeredOnStart: true; onTriggered: root.now = Date.now() }
    readonly property var scene: root.active
        ? L.scene({ now: root.now, o: root.options, glances: root.glances, timer: root.timer, chargingSince: root.chargingSince, workspaceAt: root.workspaceAt })
        : ({ name: "" })

    clip: true

    // A host that keeps its own content underneath (island style) gives its fill colour here, so
    // the scenes cover it while they show.
    property color backdrop: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: root.backdrop
        opacity: root.shown ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 240 } }
    }

    // Each scene rolls in from below and out upwards.
    component Scene: Item {
        id: sc
        property string name: ""
        // options.nativeClock: the host draws its own clock (island style), so only the date rolls in here
        readonly property bool on: (root.scene.name === sc.name && !(sc.name === "clock" && root.options.nativeClock))
            || (sc.name === "clock" && root.scene.name === "date")
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        height: parent.height
        opacity: on ? 1 : 0
        y: on ? 0 : (opacity > 0.01 ? -root.pillH * 0.6 : root.pillH * 0.6)
        scale: on ? 1 : 0.85
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
        Behavior on y { SpringAnimation { spring: 4.5; damping: 0.32; epsilon: 0.2 } }
        Behavior on scale { SpringAnimation { spring: 4.5; damping: 0.3; epsilon: 0.005 } }
    }

    // ---- clock and date: the text rolls (old up and out, new up from below)
    Scene {
        name: "clock"
        // the time (bold, rolls each minute) and, in the "datetime" face, the date beside it in grey
        Row {
            id: clockRow
            anchors.centerIn: parent
            spacing: root.pillH * 0.62
        Item {
            id: clockRoll
            anchors.verticalCenter: parent.verticalCenter
            readonly property string text: L.clockText(new Date(root.now), root.scene.name === "date", root.options.clock24 !== true)
            readonly property real textWidth: (clockRoll.flip ? b : a).implicitWidth  // the text in front only
            width: textWidth; height: root.pillH
            property bool flip: false
            property string shownText: ""
            onTextChanged: {
                if (shownText === "") { a.text = text; shownText = text; return; }
                if (text === shownText) return;
                shownText = text;
                (flip ? a : b).text = text;
                flip = !flip;
            }
            Component.onCompleted: { a.text = text; shownText = text; }
            component RollText: Text {
                property bool front: false
                anchors.horizontalCenter: parent.horizontalCenter
                color: root.ink
                font.family: root.fontFamily
                font.pixelSize: root.textPx
                font.weight: Font.Bold
                font.features: { "tnum": 1 }
                y: front ? (parent.height - height) / 2 : (opacity > 0.01 ? -height : parent.height)
                opacity: front ? 1 : 0
                Behavior on y { SpringAnimation { spring: 5; damping: 0.35; epsilon: 0.2 } }
                Behavior on opacity { NumberAnimation { duration: 200 } }
            }
            RollText { id: a; front: !clockRoll.flip }
            RollText { id: b; front: clockRoll.flip }
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.options.face === "datetime" && root.scene.name !== "date"
            text: L.clockText(new Date(root.now), true)
            color: root.dim
            font.family: root.fontFamily
            font.pixelSize: root.textPx
            font.weight: Font.Normal
        }
        }
    }

    // ---- workspace switch: the time rolls up and the workspace rolls in, then back (like the first island)
    Scene {
        name: "workspace"
        Row {
            anchors.centerIn: parent
            spacing: root.pillH * 0.3
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󰕰"
                color: root.dim
                font.family: root.glyphFamily
                font.pixelSize: Math.round(root.pillH * 0.56)
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.workspace !== null ? String(root.workspace) : ""
                color: root.ink
                font.family: root.fontFamily
                font.pixelSize: Math.round(root.pillH * 0.52)
                font.weight: Font.DemiBold
            }
        }
    }

    // ---- glances: weather, battery...
    Scene {
        name: "glance"
        Row {
            id: glanceRow
            anchors.centerIn: parent
            spacing: root.pillH * 0.3
            readonly property var g: root.scene.glance || ({})
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: glanceRow.g.glyph || ""
                visible: text !== ""
                color: glanceRow.g.color || root.accent
                font.family: root.glyphFamily
                font.pixelSize: Math.round(root.pillH * 0.58)
                SequentialAnimation on scale {
                    running: root.scene.name === "glance"; loops: Animation.Infinite
                    NumberAnimation { to: 1.12; duration: 700; easing.type: Easing.InOutSine }
                    NumberAnimation { to: 1.0; duration: 700; easing.type: Easing.InOutSine }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: glanceRow.g.text || ""
                color: root.ink
                font.family: root.fontFamily
                font.pixelSize: Math.round(root.pillH * 0.48)
                font.weight: Font.Medium
            }
        }
    }

    // ---- timer: a ring that fills as it runs, time beside it; the last 10 s pulse
    Scene {
        name: "timer"
        Row {
            id: timerRow
            anchors.centerIn: parent
            spacing: root.pillH * 0.3
            readonly property real leftSec: root.timer ? root.timer.leftSec : 0
            readonly property real done: root.timer ? L.timerDone(root.timer.leftSec, root.timer.total) : 0
            readonly property bool last: root.scene.name === "timer" && leftSec <= 10
            Item {
                id: ring
                width: root.pillH * 0.62; height: width
                anchors.verticalCenter: parent.verticalCenter
                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: Qt.rgba(1, 1, 1, 0.18); strokeWidth: 2.4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - 1.5; radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
                    }
                    ShapePath {
                        strokeColor: timerRow.last ? "#ff6b6b" : "#ffb340"; strokeWidth: 2.4; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - 1.5; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * timerRow.done
                            Behavior on sweepAngle { NumberAnimation { duration: 400 } } }
                    }
                }
                SequentialAnimation on scale {
                    running: timerRow.last; loops: Animation.Infinite
                    NumberAnimation { to: 1.18; duration: 260; easing.type: Easing.OutCubic }
                    NumberAnimation { to: 1.0; duration: 740; easing.type: Easing.InOutSine }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: L.timerText(timerRow.leftSec)
                color: timerRow.last ? "#ff6b6b" : root.ink
                font.family: root.fontFamily
                font.pixelSize: Math.round(root.pillH * 0.5)
                font.weight: Font.DemiBold
                font.features: { "tnum": 1 }
            }
        }
    }

    // ---- charging: bolt, percent and a bar with a light running along it
    Scene {
        name: "charge"
        Row {
            id: chargeRow
            anchors.centerIn: parent
            spacing: root.pillH * 0.28
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "󱐋"
                color: "#7be08f"
                font.family: root.glyphFamily
                font.pixelSize: Math.round(root.pillH * 0.6)
                SequentialAnimation on opacity {
                    running: root.scene.name === "charge"; loops: Animation.Infinite
                    NumberAnimation { to: 0.45; duration: 500 } NumberAnimation { to: 1; duration: 500 }
                }
            }
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.batteryPercent >= 0 ? root.batteryPercent + "%" : ""
                color: "#7be08f"
                font.family: root.fontFamily
                font.pixelSize: Math.round(root.pillH * 0.48)
                font.weight: Font.DemiBold
            }
            Rectangle {
                id: bar
                anchors.verticalCenter: parent.verticalCenter
                width: root.pillH * 1.9; height: root.pillH * 0.2; radius: height / 2
                color: "#1e3a24"; clip: true
                Rectangle {
                    height: parent.height; radius: parent.radius; color: "#7be08f"
                    width: root.scene.name === "charge" ? parent.width * Math.max(0.05, root.batteryPercent / 100) : 0
                    Behavior on width { NumberAnimation { duration: 900; easing.type: Easing.OutCubic } }
                }
                Rectangle {
                    width: parent.height * 3; height: parent.height; radius: parent.radius; color: Qt.rgba(1, 1, 1, 0.55)
                    NumberAnimation on x { running: root.scene.name === "charge"; loops: Animation.Infinite; from: -bar.height * 3; to: bar.width; duration: 1100; easing.type: Easing.InOutQuad }
                }
            }
        }
    }

    // ---- eyes
    Scene {
        name: "eyes"
        Item {
            id: eyes
            anchors.centerIn: parent
            width: root.pillH * 2.0; height: root.pillH * 0.9
            readonly property bool live: root.scene.name === "eyes"
            property string mood: "normal"
            property real lookX: 0
            property real lookY: 0
            property real lid: 0          // 0 open .. 1 closed (blink)
            Behavior on lookX { SpringAnimation { spring: 7; damping: 0.42; epsilon: 0.01 } }
            Behavior on lookY { SpringAnimation { spring: 7; damping: 0.42; epsilon: 0.01 } }
            Behavior on lid { NumberAnimation { duration: eyes.lid > 0.5 ? 120 : 70; easing.type: Easing.InOutQuad } }
            rotation: mood === "curious" ? 8 : 0
            Behavior on rotation { SpringAnimation { spring: 3; damping: 0.3; epsilon: 0.1 } }
            // a little hop when they wake up or get surprised
            property real hop: 0
            transform: Translate { y: -eyes.hop }
            SequentialAnimation {
                id: hopAnim
                NumberAnimation { target: eyes; property: "hop"; to: root.pillH * 0.12; duration: 120; easing.type: Easing.OutQuad }
                NumberAnimation { target: eyes; property: "hop"; to: 0; duration: 380; easing.type: Easing.OutBounce }
            }
            onLiveChanged: if (live) { hopAnim.restart(); eyes.mood = L.nextMood(Math.random(), Date.now() - root.idleSince); }
            onMoodChanged: if (mood === "surprised") hopAnim.restart()

            // looking around, unless the cursor is near (then they follow it)
            readonly property var follow: root.pointer ? L.followCursor(root.pointer.dx, root.pointer.dy, root.reach) : null
            onFollowChanged: if (follow) { lookX = follow.x; lookY = follow.y; }
            Timer {
                id: wander
                running: eyes.live && !eyes.follow
                interval: 1200
                onTriggered: {
                    const l = L.nextLook(Math.random(), Math.random(), Math.random());
                    eyes.lookX = l.x; eyes.lookY = l.y; interval = l.holdMs; restart();
                }
            }
            // blinking (sometimes twice)
            Timer {
                id: blink
                running: eyes.live && eyes.mood !== "happy"
                interval: 2200
                property bool again: false
                onTriggered: {
                    eyes.lid = 1; open.restart();
                    const b = L.nextBlink(Math.random(), Math.random());
                    again = b.double; interval = b.inMs; restart();
                }
            }
            Timer { id: open; interval: 110; onTriggered: { eyes.lid = 0; if (blink.again) { blink.again = false; twice.restart(); } } }
            Timer { id: twice; interval: 170; onTriggered: { eyes.lid = 1; open.restart(); } }
            // the mood changes now and then
            Timer {
                running: eyes.live; interval: 4000; repeat: true
                onTriggered: if (eyes.mood !== "surprised") eyes.mood = L.nextMood(Math.random(), Date.now() - root.idleSince)
            }

            component Eye: Item {
                id: eye
                property real size: 1
                width: root.pillH * 0.5 * size
                height: root.pillH * 0.74 * size
                anchors.verticalCenter: parent.verticalCenter
                Behavior on width { SpringAnimation { spring: 5; damping: 0.3; epsilon: 0.2 } }
                Behavior on height { SpringAnimation { spring: 5; damping: 0.3; epsilon: 0.2 } }
                readonly property real open: eyes.mood === "sleepy" ? 0.38 : 1
                // the white of the eye, squeezed shut when blinking
                Rectangle {
                    id: white
                    visible: eyes.mood !== "happy"
                    width: parent.width
                    height: Math.max(1.5, parent.height * eye.open * (1 - eyes.lid))
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: eyes.mood === "sleepy" ? parent.height * 0.18 : 0
                    radius: Math.min(width, height) / 2
                    color: root.ink
                    clip: true
                    Behavior on height { NumberAnimation { duration: 90 } }
                    // pupil and its shine
                    Rectangle {
                        id: pupil
                        readonly property real r: Math.min(eye.width, eye.height) * (eyes.mood === "surprised" ? 0.4 : 0.64)
                        width: r; height: r; radius: r / 2
                        color: "#141418"
                        x: (white.width - width) / 2 + eyes.lookX * (white.width - width) * 0.42
                        y: (white.height - height) / 2 + eyes.lookY * Math.max(0, white.height - height) * 0.42
                        Behavior on width { SpringAnimation { spring: 6; damping: 0.35; epsilon: 0.1 } }
                        Rectangle { width: parent.width * 0.34; height: width; radius: width / 2; color: "white"; x: parent.width * 0.56; y: parent.height * 0.14 }
                    }
                }
                // happy: ^ ^
                Shape {
                    visible: eyes.mood === "happy"
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        strokeColor: root.ink; strokeWidth: Math.max(2, root.pillH * 0.11); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                        startX: eye.width * 0.1; startY: eye.height * 0.66
                        PathQuad { x: eye.width * 0.9; y: eye.height * 0.66; controlX: eye.width * 0.5; controlY: eye.height * 0.02 }
                    }
                }
            }
            Row {
                anchors.centerIn: parent
                spacing: root.pillH * 0.3
                Eye { size: eyes.mood === "curious" ? 1.18 : eyes.mood === "surprised" ? 1.15 : 1 }
                Eye { size: eyes.mood === "curious" ? 0.88 : eyes.mood === "surprised" ? 1.15 : 1 }
            }
            // sleepy: a small "z" floats up now and then
            Text {
                id: zee
                visible: eyes.mood === "sleepy" && eyes.live
                text: "z"
                color: root.dim
                font.family: root.fontFamily
                font.pixelSize: Math.round(root.pillH * 0.34)
                x: eyes.width + 2
                SequentialAnimation on y {
                    running: zee.visible; loops: Animation.Infinite
                    NumberAnimation { from: eyes.height * 0.3; to: -eyes.height * 0.3; duration: 1600; easing.type: Easing.OutSine }
                    PauseAnimation { duration: 600 }
                }
                SequentialAnimation on opacity {
                    running: zee.visible; loops: Animation.Infinite
                    NumberAnimation { from: 0; to: 1; duration: 400 } NumberAnimation { to: 0; duration: 1200 } PauseAnimation { duration: 600 }
                }
            }
        }
    }
    Timer { id: moodBack; interval: 1400; onTriggered: eyes.mood = "normal" }

    // ---- light sweep: a soft streak runs across the glass every few seconds
    Rectangle {
        id: sweep
        visible: root.active && root.options.sweep !== false
        width: root.pillH * 0.9; height: root.height * 1.6
        y: -root.height * 0.3
        rotation: 20
        color: Qt.rgba(1, 1, 1, 0.13)
        x: -width * 2
        SequentialAnimation on x {
            running: sweep.visible; loops: Animation.Infinite
            PauseAnimation { duration: 5200 }
            NumberAnimation { from: -sweep.width * 2; to: root.width + sweep.width; duration: 1100; easing.type: Easing.InOutCubic }
        }
    }
}
