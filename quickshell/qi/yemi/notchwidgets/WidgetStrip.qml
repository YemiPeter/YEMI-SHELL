// YEMI-Shell: the island's widget strip (owner's pick, 2026-12-24: Toppnotch's card layout, approved
// preview; "the pattern for all my cards"). One row of same-height cards on the island: small grey
// title top-left, one accent icon top-right, the main thing big in the middle, a row of pills or one
// round key at the bottom; the accent is the wallpaper's colour. More cards than fit scroll sideways.
// Its own tab row sits under the island (rosa's notchNav while this view shows: Home, Widgets, Music,
// Calendar, Clipboard, Edit, Add; patch rosawidgetstrip in qi/tools/qi-yemi.py).
//   Edit: the cards wiggle; "-" removes one, dragging one sideways moves it.
//   Add:  the cards not on the strip yet, each with a "+"; a tap adds it at the end.
// The card list is Flags.islandWidgets (services/WidgetStrip.qml); logic in notchwidgets.js.
// NotchHome loads this as its "widgets" view and hands itself in as `home` (weather, events, timers,
// player), so the cards read the same data as Home.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Widgets
import qs.qi.services
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../notchhome/notchhome.js" as NH
import "notchwidgets.js" as W

Item {
    id: strip
    objectName: "notchWidgetStrip"

    property var home: null              // NotchHome (weather, upcoming, timers, player...)
    property real u: 1
    property bool active: true
    signal pageRequested(int page)       // a rosa page: 3 music, 5 camera, 7 clipboard, 14 storage
    signal viewRequested(string view)    // a NotchHome card: "calendar"

    readonly property color cream: QsSingletons.Theme.cream
    readonly property color accent: QsSingletons.Theme.vermLit
    readonly property color ink: "#111111"   // on the accent
    readonly property color dim: "#8e8e93"
    readonly property color cardTop: "#393a41"      // look C: lit from the top, the bottom still
    readonly property color cardBottom: "#24252a"   // lighter than the island so the edge reads
    readonly property color well: "#1f2024"
    readonly property color off: "#2a2b30"
    readonly property string font: QsSingletons.Theme.font
    readonly property string mdi: "Material Design Icons"
    readonly property bool reduce: SettingsPreferences.accessibility.reduceMotion

    readonly property bool editing: QsServices.WidgetStrip.editing
    readonly property bool adding: QsServices.WidgetStrip.adding
    readonly property var shown: QsServices.WidgetStrip.layout.list
    onActiveChanged: if (!active) QsServices.WidgetStrip.done()
    Component.onDestruction: QsServices.WidgetStrip.done()

    // ---- data the cards need beyond Home's -------------------------------------------------------
    SystemClock { id: clock; precision: SystemClock.Minutes }

    property var disk: null    // {total, used} of /
    Process {
        id: df
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector { id: dfOut; onStreamFinished: strip.disk = W.parseDf(dfOut.text) }
    }
    Timer {
        interval: 60000; repeat: true; triggeredOnStart: true
        running: strip.active && strip.shown.indexOf("storage") >= 0
        onTriggered: if (!df.running) df.running = true
    }

    readonly property var deviceList: W.devices((UPower.devices ? UPower.devices.values : []).map(d => ({
        type: d.type, percentage: d.percentage, model: d.model, isLaptopBattery: d.isLaptopBattery })), 3)

    // ---- the row ---------------------------------------------------------------------------------
    readonly property real shadowRoom: 20 * u   // the cards' shadows reach past the row
    readonly property real frameNudge: (W.PAD * 2 - 2 * 16) / 2   // 6: see the row's y
    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: -strip.shadowRoom
        clip: true
        contentWidth: row.width + 2 * strip.shadowRoom
        contentHeight: height
        flickableDirection: Flickable.HorizontalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: !strip.editing
        // a mouse wheel scrolls sideways too
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse
            onWheel: e => { flick.contentX = Math.max(0, Math.min(flick.contentWidth - flick.width, flick.contentX - e.angleDelta.y)) }
        }

        Row {
            id: row
            // rosa's page frame starts 16 px down, but the island leaves 22 a side round the cards:
            // 6 more keeps the cards 22 px from every edge, top as bottom (owner, 2026-12-24)
            x: strip.shadowRoom; y: strip.shadowRoom + strip.frameNudge
            height: flick.height - 2 * strip.shadowRoom
            spacing: W.GAP * strip.u

            Repeater {
                id: cards
                model: strip.shown
                delegate: Item {
                    id: slot
                    required property string modelData
                    required property int index
                    readonly property var meta: W.CATALOG[modelData]
                    objectName: "widgetCard-" + modelData
                    width: meta.width * strip.u
                    height: W.CARD_H * strip.u
                    anchors.verticalCenter: parent ? parent.verticalCenter : undefined
                    z: drag.active ? 10 : 0

                    // the card at scale 1, scaled to the island
                    Item {
                        id: face
                        width: slot.meta.width
                        height: W.CARD_H
                        scale: strip.u
                        transformOrigin: Item.TopLeft
                        transform: Translate { x: drag.active ? drag.translation.x / strip.u : 0 }

                        // look C (owner, 2026-12-24): the card pops out of the island: lit from the top,
                        // with a soft shadow round it; no bright line along the top (it read as flat).
                        // the shadow spreads all round the card (owner, 2026-12-24: "no shadow on top"),
                        // a little deeper below; its corners match the card's
                        RectangularShadow {
                            anchors.fill: parent
                            radius: W.CARD_R
                            offset.y: drag.active ? 10 : 4
                            blur: drag.active ? 26 : 16
                            spread: 1
                            color: "#e6000000"
                        }
                        Shape {
                            anchors.fill: parent
                            preferredRendererType: Shape.CurveRenderer
                            ShapePath {
                                strokeWidth: -1
                                fillGradient: LinearGradient {
                                    x1: 0; y1: 0; x2: 0; y2: W.CARD_H
                                    GradientStop { position: 0; color: strip.cardTop }
                                    GradientStop { position: 1; color: strip.cardBottom }
                                }
                                PathSvg { path: W.squircle(slot.meta.width, W.CARD_H, W.CARD_R) }
                            }
                            ShapePath {
                                fillColor: "transparent"
                                strokeWidth: 1
                                strokeGradient: LinearGradient {
                                    x1: 0; y1: 0; x2: 0; y2: W.CARD_H
                                    GradientStop { position: 0; color: "#12ffffff" }
                                    GradientStop { position: 0.5; color: "#05ffffff" }
                                    GradientStop { position: 1; color: "#00ffffff" }
                                }
                                PathSvg { path: W.squircle(slot.meta.width, W.CARD_H, W.CARD_R) }
                            }
                        }

                        // wiggle while editing
                        rotation: 0
                        SequentialAnimation on rotation {
                            running: strip.editing && !strip.reduce && !drag.active
                            loops: Animation.Infinite
                            alwaysRunToEnd: true
                            NumberAnimation { to: slot.index % 2 ? 0.8 : -0.8; duration: 130; easing.type: Easing.InOutSine }
                            NumberAnimation { to: slot.index % 2 ? -0.8 : 0.8; duration: 130; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 0; duration: 130; easing.type: Easing.InOutSine }
                        }

                        Text {
                            visible: ["music", "calendar", "timer", "awake"].indexOf(slot.modelData) < 0
                            x: 16; y: 13
                            text: slot.modelData === "weather" ? strip.place() : slot.meta.title
                            width: parent.width - 52; elide: Text.ElideRight
                            color: strip.dim
                            font.family: strip.font; font.pixelSize: 11; font.weight: Font.DemiBold
                        }
                        Text {
                            visible: ["music", "calendar", "timer", "awake"].indexOf(slot.modelData) < 0
                            anchors.right: parent.right; anchors.rightMargin: 14; y: 10
                            text: slot.meta.icon
                            color: strip.accent
                            font.family: strip.mdi; font.pixelSize: 16
                        }

                        Loader {
                            anchors.fill: parent
                            opacity: strip.adding ? 0.3 : 1
                            sourceComponent: ({ music: musicCard, weather: weatherCard, calendar: calendarCard, timer: timerCard,
                                                storage: storageCard, awake: awakeCard, camera: cameraCard, devices: devicesCard,
                                                clipboard: clipCard, notes: notesCard })[slot.modelData]
                        }

                        // editing and adding cover the card: its own taps are off
                        MouseArea { anchors.fill: parent; visible: strip.editing || strip.adding; enabled: visible
                            onClicked: if (strip.adding) QsServices.WidgetStrip.add(slot.modelData) }

                        // "-" to remove (edit)
                        Rectangle {
                            objectName: "widgetRemove-" + slot.modelData
                            visible: strip.editing
                            x: -7; y: -7; width: 22; height: 22; radius: 11
                            color: removeHover.hovered ? "#ef4444" : "#3a3a40"
                            Text { anchors.centerIn: parent; text: "−"; color: strip.cream; font.pixelSize: 15; font.weight: Font.Bold }
                            HoverHandler { id: removeHover; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: QsServices.WidgetStrip.remove(slot.modelData) }
                            Accessible.role: Accessible.Button
                            Accessible.name: "Remove " + slot.meta.title
                        }
                        // "+" to add (adding)
                        Rectangle {
                            objectName: "widgetAdd-" + slot.modelData
                            visible: strip.adding
                            anchors.centerIn: parent
                            width: 44; height: 44; radius: 22
                            color: strip.accent
                            Text { anchors.centerIn: parent; text: "+"; color: strip.ink; font.pixelSize: 26; font.weight: Font.DemiBold }
                        }
                    }

                    // drag sideways to reorder (edit)
                    DragHandler {
                        id: drag
                        enabled: strip.editing
                        target: null
                        yAxis.enabled: false
                        cursorShape: active ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                        onActiveChanged: if (!active) {
                            const centre = (slot.x + translation.x) / strip.u + slot.meta.width / 2;
                            const to = W.dropIndex(QsServices.WidgetStrip.cards, centre);
                            if (to !== slot.index) QsServices.WidgetStrip.move(slot.index, to);
                        }
                    }
                }
            }

            // "Add widget": while editing, or when the strip is empty
            Rectangle {
                objectName: "widgetAddCard"
                visible: QsServices.WidgetStrip.layout.addCard
                anchors.verticalCenter: parent.verticalCenter
                width: W.ADD_W * strip.u; height: W.CARD_H * strip.u
                radius: 20 * strip.u
                color: addHover.hovered ? "#101012" : "transparent"
                border.color: "#3a3b40"; border.width: 1.5
                Column {
                    anchors.centerIn: parent
                    spacing: 6 * strip.u
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "+"; color: strip.accent; font.pixelSize: 30 * strip.u }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Add widget"; color: strip.dim; font.family: strip.font; font.pixelSize: 11 * strip.u }
                }
                HoverHandler { id: addHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: QsServices.WidgetStrip.toggleAdd() }
            }

            // nothing left to add
            Text {
                visible: strip.adding && QsServices.WidgetStrip.addable.length === 0
                anchors.verticalCenter: parent.verticalCenter
                text: "Every widget is on the strip"
                color: strip.dim; font.family: strip.font; font.pixelSize: 13 * strip.u
            }
        }
    }

    // ---- helpers ---------------------------------------------------------------------------------
    function place() {
        const w = home ? home.weather : null;
        const city = NH.cityLabel ? NH.cityLabel(w ? w.city : "", home ? home.typedPlace : "") : (w ? w.city : "");
        return (city || "Weather") + "  ↗";
    }
    component Tap: TapHandler {
        enabled: !strip.editing && !strip.adding
    }
    component Pointer: HoverHandler { cursorShape: Qt.PointingHandCursor; enabled: !strip.editing && !strip.adding }
    component Key: Rectangle {
        property string glyph: ""
        property bool filled: true
        signal pressed()
        width: 28; height: 28; radius: 14
        RectangularShadow { anchors.fill: parent; z: -1; radius: 14; offset.y: 3; blur: 9; color: "#b3000000"; visible: parent.filled }
        color: filled ? strip.accent : (kh.hovered ? "#34343a" : strip.off)
        scale: kh.hovered ? 1.08 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
        Text { anchors.centerIn: parent; text: parent.glyph; font.family: strip.mdi; font.pixelSize: 16; color: parent.filled ? strip.ink : strip.cream }
        HoverHandler { id: kh; cursorShape: Qt.PointingHandCursor; enabled: !strip.editing && !strip.adding }
        TapHandler { enabled: !strip.editing && !strip.adding; onTapped: parent.pressed() }
    }

    // ---- the cards -------------------------------------------------------------------------------
    Component {
        id: musicCard
        Item {
            id: musicItem
            readonly property var p: strip.home ? strip.home.player : null
            readonly property bool playing: !!p && p.isPlaying === true
            RectangularShadow { x: 16; y: 16; width: 58; height: 58; radius: 14; offset.y: 4; blur: 12; color: "#cc000000" }
            ClippingRectangle {
                id: art
                x: 16; y: 16; width: 58; height: 58; radius: 14
                color: Qt.darker(strip.accent, 2)
                Rectangle {
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0; color: Qt.darker(strip.accent, 1.1) }
                        GradientStop { position: 1; color: Qt.darker(strip.accent, 2.6) }
                    }
                }
                Text { anchors.centerIn: parent; visible: cover.status !== Image.Ready; text: "󰝚"; font.family: strip.mdi; font.pixelSize: 26; color: strip.cream }
                Image { id: cover; anchors.fill: parent; source: musicItem.p && musicItem.p.trackArtUrl ? musicItem.p.trackArtUrl : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; visible: status === Image.Ready }
            }
            Column {
                x: 86; y: 22; spacing: 2
                width: parent.width - 100
                Text { width: parent.width; elide: Text.ElideRight; text: NH.trackTitle(parent.parent.p); color: strip.cream; font.family: strip.font; font.pixelSize: 16; font.weight: Font.DemiBold }
                Text { width: parent.width; elide: Text.ElideRight; text: NH.trackArtist(parent.parent.p); color: strip.dim; font.family: strip.font; font.pixelSize: 12 }
            }
            // little level bars that dance while playing
            Row {
                x: 16; y: 108; spacing: 3
                Repeater {
                    model: 12
                    Rectangle {
                        required property int index
                        readonly property real rest: [8, 14, 10, 18, 22, 12, 20, 16, 9, 15, 19, 11][index]
                        width: 3; radius: 1.5; y: 22 - height
                        height: rest
                        color: strip.accent
                        opacity: parent.parent.playing ? 1 : 0.35
                        SequentialAnimation on height {
                            running: parent.parent.playing && !strip.reduce && strip.active
                            loops: Animation.Infinite
                            NumberAnimation { to: 4 + (index * 7) % 18; duration: 260 + (index % 4) * 70; easing.type: Easing.InOutSine }
                            NumberAnimation { to: 6 + (index * 11) % 16; duration: 240 + (index % 3) * 80; easing.type: Easing.InOutSine }
                        }
                    }
                }
            }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 18; y: 104; spacing: 14
                Repeater {
                    model: ["󰒮", parent.parent.playing ? "󰏤" : "󰐊", "󰒭"]
                    Text {
                        required property string modelData
                        required property int index
                        text: modelData; font.family: strip.mdi; font.pixelSize: 24; color: strip.cream
                        opacity: mh.hovered ? 1 : 0.85
                        HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor; enabled: !strip.editing && !strip.adding }
                        TapHandler {
                            enabled: !strip.editing && !strip.adding
                            onTapped: {
                                const p = strip.home ? strip.home.player : null;
                                if (!p) return;
                                if (index === 0) p.previous(); else if (index === 1) p.togglePlaying(); else p.next();
                            }
                        }
                    }
                }
            }
            // the cover and title open the Music page
            Item { x: 16; y: 16; width: parent.width - 32; height: 58; Pointer {} Tap { onTapped: strip.pageRequested(3) } }
        }
    }

    Component {
        id: weatherCard
        Item {
            readonly property var w: strip.home ? strip.home.weather : null
            readonly property bool ok: !!w && w.available === true
            readonly property var today: strip.home ? strip.home.today : null
            Text { x: 16; y: 34; text: NH.tempLabel(parent.w ? parent.w.tempC : 0, parent.ok); color: strip.cream; font.family: strip.font; font.pixelSize: 44; font.weight: Font.DemiBold }
            Image { anchors.right: parent.right; anchors.rightMargin: 14; y: 40; width: 40; height: 40; sourceSize: Qt.size(80, 80); source: strip.home ? strip.home.weatherArt : ""; visible: parent.ok }
            Text {
                x: 16; y: 114; width: parent.width - 32; elide: Text.ElideRight
                text: !parent.ok ? "Weather unavailable"
                    : String(parent.w.description || "") + (parent.today ? " · " + NH.weatherLine("", parent.today.tempMax, parent.today.tempMin) : "")
                color: strip.dim; font.family: strip.font; font.pixelSize: 11
            }
            Pointer {} Tap { onTapped: strip.pageRequested(1) }
        }
    }

    Component {
        id: calendarCard
        Item {
            readonly property var next: strip.home && strip.home.upcoming && strip.home.upcoming.length ? strip.home.upcoming[0] : null
            Text { x: 16; y: 16; text: W.monthShort(clock.date); color: strip.cream; font.family: strip.font; font.pixelSize: 24; font.weight: Font.Bold }
            Row {
                anchors.right: parent.right; anchors.rightMargin: 16; y: 12; spacing: 14
                Repeater {
                    model: W.weekLine(clock.date)
                    Column {
                        required property var modelData
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.letter; color: strip.dim; font.family: strip.font; font.pixelSize: 9 }
                        Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.day; color: modelData.today ? strip.accent : strip.cream; font.family: strip.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                    }
                }
            }
            Rectangle {
                x: 14; y: 66; width: parent.width - 28; height: 64; radius: 12; color: strip.well
                Rectangle { x: 10; y: 12; width: 3; height: 40; radius: 1.5; color: parent.parent.next ? parent.parent.next.colour : strip.off }
                Column {
                    x: 22; y: 12; spacing: 3; width: parent.width - 32
                    Text { width: parent.width; elide: Text.ElideRight; text: parent.parent.parent.next ? parent.parent.parent.next.title : "Nothing coming up"; color: strip.cream; font.family: strip.font; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Text { width: parent.width; elide: Text.ElideRight; text: parent.parent.parent.next ? parent.parent.parent.next.when : "Your day is free"; color: strip.dim; font.family: strip.font; font.pixelSize: 11 }
                }
            }
            Pointer {} Tap { onTapped: strip.viewRequested("calendar") }
        }
    }

    Component {
        id: timerCard
        Item {
            readonly property var timers: strip.home ? strip.home.timers : null
            readonly property var t: strip.home ? strip.home.timer : null
            readonly property string state: strip.home ? strip.home.timerState : "idle"
            readonly property bool idle: !t || state === "idle"
            readonly property real progress: timers && t ? (timers.now, timers.progress(t)) : 0
            Text { x: 16; y: 13; text: parent.state === "ringing" ? "Time's up" : "Focus timer"; color: strip.dim; font.family: strip.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            Shape {
                id: ring
                anchors.horizontalCenter: parent.horizontalCenter
                y: 32; width: 76; height: 76
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: strip.off; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 38; centerY: 38; radiusX: 33; radiusY: 33; startAngle: 0; sweepAngle: 360 }
                }
                ShapePath {
                    strokeColor: strip.accent; strokeWidth: 6; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                    PathAngleArc { centerX: 38; centerY: 38; radiusX: 33; radiusY: 33; startAngle: -90; sweepAngle: 360 * Math.max(0.001, ring.parent.idle ? 0.001 : 1 - ring.parent.progress) }
                }
            }
            Text {
                anchors.centerIn: ring
                text: parent.idle ? "25:00" : W.mmss(strip.home ? strip.home.timerLeft : 0)
                color: strip.cream; font.family: strip.font; font.pixelSize: 17; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
            }
            Key {
                objectName: "widgetTimerKey"
                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 12
                glyph: parent.state === "ringing" ? "󰅖" : parent.idle || parent.state === "paused" ? "󰐊" : "󰏤"
                onPressed: {
                    const p = parent;
                    if (!p.timers) return;
                    if (p.idle) p.timers.start(25 * 60, NH.chipLabel(25));
                    else if (p.state === "ringing") p.timers.dismiss(p.t.id);
                    else p.timers.toggle(p.t.id);
                }
            }
            Key {
                visible: !parent.idle && parent.state !== "ringing"
                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 12
                filled: false; glyph: "󰅖"
                onPressed: if (parent.timers && parent.t) parent.timers.cancel(parent.t.id)
            }
        }
    }

    Component {
        id: storageCard
        Item {
            readonly property var s: strip.disk ? W.storageLine(strip.disk.used, strip.disk.total) : { big: "--", small: "" }
            Row {
                x: 16; y: 36; spacing: 6
                Text { id: big; text: parent.parent.s.big; color: strip.cream; font.family: strip.font; font.pixelSize: 40; font.weight: Font.DemiBold }
                Text { anchors.baseline: big.baseline; text: parent.parent.s.small; color: strip.dim; font.family: strip.font; font.pixelSize: 11 }
            }
            Row {
                x: 16; y: 108; spacing: 4
                Repeater {
                    model: 8
                    Rectangle {
                        required property int index
                        width: 15; height: 22; radius: 6
                        color: index < W.pills(strip.disk ? strip.disk.used / strip.disk.total : 0, 8) ? strip.accent : strip.off
                    }
                }
            }
            Pointer {} Tap { onTapped: strip.pageRequested(14) }
        }
    }

    Component {
        id: awakeCard
        Item {
            readonly property bool on: KeepAwake.enabled
            Text { x: 16; y: 13; text: "Stay awake"; color: strip.dim; font.family: strip.font; font.pixelSize: 11; font.weight: Font.DemiBold }
            Text { x: 16; y: 40; text: "󰅶"; font.family: strip.mdi; font.pixelSize: 34; color: parent.on ? strip.accent : strip.cream }
            Text { x: 16; y: 110; text: parent.on ? "On" : "Off"; color: strip.cream; font.family: strip.font; font.pixelSize: 16; font.weight: Font.DemiBold }
            Rectangle {
                objectName: "widgetAwakeSwitch"
                anchors.right: parent.right; anchors.rightMargin: 14; y: 106
                width: 50; height: 28; radius: 14
                color: parent.on ? strip.accent : "#202126"
                border.width: 1; border.color: parent.on ? "transparent" : "#14000000"
                Behavior on color { ColorAnimation { duration: 160 } }
                RectangularShadow { x: knob.x; y: knob.y; width: 22; height: 22; radius: 11; offset.y: 2; blur: 6; color: "#b3000000" }
                Rectangle {
                    id: knob
                    x: parent.parent.on ? parent.width - width - 3 : 3; y: 3; width: 22; height: 22; radius: 11
                    color: parent.parent.on ? strip.ink : strip.cream
                    Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutBack; easing.overshoot: 1.6 } }
                }
            }
            Pointer {} Tap { onTapped: KeepAwake.toggle() }
            Accessible.role: Accessible.CheckBox
            Accessible.name: "Stay awake"
            Accessible.checked: on
        }
    }

    Component {
        id: cameraCard
        Item {
            Rectangle {
                x: 14; y: 34; width: parent.width - 28; height: 102; radius: 12
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.darker(strip.accent, 4.5) }
                    GradientStop { position: 1; color: "#101110" }
                }
                Column {
                    anchors.centerIn: parent; spacing: 4
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "󰄀"; font.family: strip.mdi; font.pixelSize: 24; color: strip.cream; opacity: 0.8 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Tap to look"; color: strip.dim; font.family: strip.font; font.pixelSize: 11 }
                }
            }
            Pointer {} Tap { onTapped: strip.pageRequested(5) }
        }
    }

    Component {
        id: devicesCard
        Item {
            Column {
                x: 16; y: 38; spacing: 10
                visible: strip.deviceList.length > 0
                Repeater {
                    model: strip.deviceList
                    Row {
                        required property var modelData
                        spacing: 8
                        Text { text: modelData.icon; font.family: strip.mdi; font.pixelSize: 16; color: strip.cream; width: 18 }
                        Text { text: modelData.name; color: strip.cream; font.family: strip.font; font.pixelSize: 12; width: 82; elide: Text.ElideRight }
                        Rectangle {
                            anchors.verticalCenter: parent.verticalCenter
                            width: 62; height: 8; radius: 4; color: strip.off
                            Rectangle { width: Math.max(8, parent.width * modelData.level); height: 8; radius: 4; color: modelData.level <= 0.2 ? "#ef4444" : strip.accent }
                        }
                    }
                }
            }
            Column {
                visible: strip.deviceList.length === 0
                x: 16; y: 46; spacing: 4
                Text { text: "No devices"; color: strip.cream; font.family: strip.font; font.pixelSize: 14; font.weight: Font.DemiBold }
                Text { text: "Mice, keyboards and buds\nwith a battery show here"; color: strip.dim; font.family: strip.font; font.pixelSize: 11 }
            }
        }
    }

    Component {
        id: clipCard
        Item {
            readonly property var clips: (ShelfState.clips || []).slice(0, 3)
            Column {
                x: 14; y: 36; spacing: 6
                Repeater {
                    model: parent.parent.clips
                    Rectangle {
                        required property var modelData
                        required property int index
                        width: 192; height: 28; radius: 8; color: strip.well
                        Text {
                            x: 10; anchors.verticalCenter: parent.verticalCenter; width: 172; elide: Text.ElideRight
                            text: W.clipLine(modelData.text, modelData.kind || modelData.type)
                            color: index ? strip.dim : strip.cream; font.family: strip.font; font.pixelSize: 11
                        }
                    }
                }
            }
            Text { visible: parent.clips.length === 0; x: 16; y: 50; text: "Nothing copied yet"; color: strip.dim; font.family: strip.font; font.pixelSize: 12 }
            Pointer {} Tap { onTapped: strip.pageRequested(7) }
        }
    }

    Component {
        id: notesCard
        Item {
            readonly property var note: NotesState.notes && NotesState.notes.length ? NotesState.notes[0] : null
            Text {
                x: 16; y: 38; width: parent.width - 32; height: 96
                wrapMode: Text.Wrap; elide: Text.ElideRight; maximumLineCount: 5
                text: parent.note ? String(parent.note.text) : "No notes yet"
                color: parent.note ? strip.cream : strip.dim
                font.family: strip.font; font.pixelSize: 12; lineHeight: 1.25
            }
        }
    }
}
