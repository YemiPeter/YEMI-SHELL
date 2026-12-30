// YEMI-Shell: D, the island's volume and brightness strip (owner's picks, 2026-12-24). When the level
// changes from the keys or a device, the island morphs into a short strip: the speaker (a living sun for
// brightness: SunGlyph, or the mic) on the left, 14 steps that rise in height from left to right and
// light one per key press in the wallpaper's colour (the owner's pill colours), and the percentage in
// cream on the right, growing with the level (A, "rising steps"). Every change bounces: the newest step
// springs up and settles, a small ripple runs back through the lit steps, and the number bumps; turning
// it down dips more softly. Past 100% the steps darken and the percentage turns the boost colour, as the
// owner's pill did. Muted: dim steps and "Muted". Replaces rosa's water card (IslandBody's osdCard; patch
// rosaosdstrip in qi/tools/qi-yemi.py).
import QtQuick
import qs.qi.rosa.services
import qs.qi.services
import "../../island-shelf"
import "../../../singletons" as QsSingletons
import "notchosd.js" as O
import "steps.js" as S
import "../notchwidgets" as NW

Item {
    id: strip
    objectName: "notchOsdStrip"
    property string glyph: ""        // rosa hands these in; the strip draws its own
    property color tint: "white"

    readonly property string channel: Feedback.channel
    readonly property real value: Feedback.value
    readonly property bool muted: Feedback.flat
    readonly property var st: S.steps(value)
    readonly property color lit: st.boost ? QsSingletons.Theme.verm : QsSingletons.Theme.vermLit
    readonly property color cream: QsSingletons.Theme.cream
    readonly property bool reduce: SettingsPreferences.accessibility.reduceMotion

    // a change: which way, for the bounce (up springs, down dips)
    property int lastLit: -1
    property int way: 0
    property int kick: 0
    onStChanged: {
        const n = st.lit;
        if (lastLit >= 0 && n !== lastLit) { way = n > lastLit ? 1 : -1; kick++ }
        lastLit = n;
    }
    Connections { target: Feedback; function onPulseChanged() { if (strip.lastLit === strip.st.lit) strip.kick++ } }

    readonly property bool light: O.kindOf(strip.channel) === "light"
    // the icon on a raised key (the island's one design, pop-ups look A): filled with the wallpaper's
    // colour, a quiet grey key while muted
    NW.IconKey {
        id: icon
        anchors.left: parent.left; anchors.leftMargin: 2
        anchors.verticalCenter: parent.verticalCenter
        size: 24
        filled: !strip.muted
        tint: strip.lit
        Text {
            objectName: "notchOsdGlyph"
            anchors.centerIn: parent
            visible: !strip.light
            text: O.glyph(strip.channel, strip.value, strip.muted)
            color: strip.muted ? Qt.alpha(strip.cream, 0.55) : icon.ink
            font.family: "Material Design Icons"; font.pixelSize: 15
        }
        // brightness: a sun that shines brighter the higher it goes
        SunGlyph {
            objectName: "notchOsdSun"
            anchors.fill: parent; anchors.margins: 4
            visible: strip.light
            level: strip.value
            tint: icon.ink
            glow: "#ffc46b"   // a warm sun, whatever the theme
        }
    }

    Text {
        id: amount
        objectName: "notchOsdValue"
        anchors.right: parent.right; anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        width: 42; horizontalAlignment: Text.AlignRight
        text: strip.muted ? "Muted" : O.pct(strip.value)
        color: strip.muted ? Qt.alpha(strip.cream, 0.5) : strip.st.boost ? QsSingletons.Theme.flameCore : strip.cream
        Behavior on color { ColorAnimation { duration: 150 } }
        // the number grows with the level
        font.pixelSize: strip.muted ? 11 : S.pctSize(strip.value)
        Behavior on font.pixelSize { NumberAnimation { duration: 220; easing.type: Easing.OutBack; easing.overshoot: 2 } }
        font.weight: Font.DemiBold; font.features: { "tnum": 1 }
        transformOrigin: Item.Right
        // and bumps on every change
        SequentialAnimation {
            id: numberBump
            NumberAnimation { target: amount; property: "scale"; to: strip.way < 0 ? 0.9 : 1.22; duration: 90; easing.type: Easing.OutQuad }
            NumberAnimation { target: amount; property: "scale"; to: 1; duration: 320; easing.type: Easing.OutBack; easing.overshoot: 2.6 }
        }
        Connections { target: strip; function onKickChanged() { if (!strip.reduce) numberBump.restart() } }
    }

    Row {
        id: steps
        objectName: "notchOsdSteps"
        anchors.left: icon.right; anchors.leftMargin: 9
        anchors.right: amount.left; anchors.rightMargin: 7
        anchors.verticalCenter: parent.verticalCenter
        height: O.STEP_MAX
        spacing: 2
        readonly property real stepW: (width - (S.STEPS - 1) * spacing) / S.STEPS
        Repeater {
            model: S.STEPS
            Item {
                id: slot
                required property int index
                readonly property bool on: index < strip.st.lit
                readonly property bool newest: index === strip.st.lit - 1
                width: steps.stepW; height: steps.height
                Rectangle {
                    id: bar
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: S.stepHeight(slot.index)   // rising from left to right
                    radius: 2
                    color: slot.on ? strip.lit : Qt.alpha(strip.cream, 0.13)
                    opacity: strip.muted && slot.on ? 0.35 : 1
                    transformOrigin: Item.Bottom
                    // no colour fade: a step lights (and goes dark) at once, so its bounce is in colour
                    // the bounce: the newest step springs (or dips), the lit ones behind it ripple a little
                    SequentialAnimation {
                        id: bounce
                        property real peak: 1
                        PauseAnimation { duration: S.rippleDelay(strip.st.lit, slot.index) }
                        NumberAnimation { target: bar; property: "scale"; to: bounce.peak; duration: 90; easing.type: Easing.OutQuad }
                        NumberAnimation { target: bar; property: "scale"; to: 1; duration: 360; easing.type: Easing.OutBack; easing.overshoot: 3 }
                    }
                    Connections {
                        target: strip
                        function onKickChanged() {
                            if (strip.reduce || strip.muted) return;
                            const p = S.bouncePeak(strip.st.lit, slot.index, strip.way);
                            if (p === 1) return;
                            bounce.peak = p;
                            bounce.restart();
                        }
                    }
                }
            }
        }
    }
}
