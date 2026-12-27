// YEMI-Shell: an app using the camera or the mic, on the resting island (owner, 2026-12-26: "1, 2, 4, 5"; notchrest.js
// MICCAMS): who (default: a lens or a mic, the app, voice bars), badges (the clock and round badges), capsule (the app
// in tinted glass) or mute (the app and a Mute key). Green for the camera, orange for the mic, grey once muted. The
// bars only show that the mic is open: they do not follow the voice (that would mean listening to it).
// The window asks hitsMute() on a press, so Mute never opens the island.
import QtQuick
import "../islandstyle.js" as ST
import "notchrest.js" as R

Item {
    id: mc
    property string look: "who"
    property bool cam: false
    property bool mic: false
    property string app: ""
    property int more: 0
    property bool muted: false
    property color accent: "#bcaee0"
    property date now: new Date()
    property bool showTime: true          // off: the bar shows the time, so no clock here (Flags.islandShowsTime)
    property real h: 38
    readonly property real k: h / 38
    readonly property string face: R.normMicCam(look)
    readonly property bool silent: mic && muted
    readonly property color camInk: "#8ce99a"
    readonly property color micInk: muted ? "#8f93a0" : "#ffc078"
    readonly property string micGlyph: muted ? "\u{f036d}" : "\u{f036c}"
    readonly property string who: R.micCamWho(app, more, cam)
    readonly property var p: R.parts(now)
    property int step: 0
    Timer { interval: 120; repeat: true; running: mc.visible && mc.face === "who" && mc.mic && !mc.muted; onTriggered: mc.step++ }
    function hitsMute(pt) {
        if (!mc.visible || mc.face !== "mute" || !mc.mic) return false;
        var q = muteKey.mapFromItem(null, pt.x, pt.y);
        return q.x >= -4 && q.y >= -8 && q.x <= muteKey.width + 4 && q.y <= muteKey.height + 8;
    }
    implicitWidth: row.implicitWidth
    implicitHeight: h

    component T: Text { color: "#f0f0f2"; font.family: "Inter Display"; font.pixelSize: 14 * mc.k; font.weight: Font.DemiBold; font.features: { "tnum": 1 }; anchors.verticalCenter: parent.verticalCenter }
    component G: Text { font.family: ST.ICON_FONT; font.pixelSize: 15 * mc.k; anchors.verticalCenter: parent.verticalCenter }
    component Badge: Rectangle { id: b
        property string glyph
        property color hi
        property color lo
        width: 24 * mc.k; height: width; radius: width / 2; anchors.verticalCenter: parent.verticalCenter
        gradient: Gradient { GradientStop { position: 0; color: b.hi } GradientStop { position: 1; color: b.lo } }
        Rectangle { x: parent.width * 0.21; y: 2 * mc.k; width: parent.width * 0.58; height: 7 * mc.k; radius: height / 2; color: "#38ffffff" }
        Text { anchors.centerIn: parent; text: b.glyph; font.family: ST.ICON_FONT; font.pixelSize: 14 * mc.k; color: "white" } }
    component MicBadge: Badge { glyph: mc.micGlyph; hi: mc.muted ? "#868e96" : "#ffb14e"; lo: mc.muted ? "#495057" : "#e8590c" }

    Row {
        id: row
        objectName: "micCamFace-" + mc.face
        anchors.centerIn: parent
        height: parent.height
        spacing: 9 * mc.k

        // badges: the clock, then a badge for each
        Row { visible: mc.showTime && (mc.face === "badges"); spacing: 1; height: parent.height
            T { text: mc.p.h; font.pixelSize: 17 * mc.k; font.weight: Font.Bold }
            T { text: ":"; font.pixelSize: 17 * mc.k; font.weight: Font.Bold; color: mc.accent }
            T { text: mc.p.m; font.pixelSize: 17 * mc.k; font.weight: Font.Medium; color: "#a8aaa8" } }
        Row { visible: mc.face === "badges"; spacing: 5 * mc.k; height: parent.height
            Badge { objectName: "camBadge"; visible: mc.cam; glyph: "\u{f0567}"; hi: "#69db7c"; lo: "#2b8a3e" }
            MicBadge { objectName: "micBadge"; visible: mc.mic } }

        // who: a lens (or the mic), the app, the bars
        Item { objectName: "camLens"; visible: mc.face === "who" && mc.cam; width: 28 * mc.k; height: width; anchors.verticalCenter: parent.verticalCenter
            Rectangle { anchors.fill: parent; radius: width / 2; gradient: Gradient { GradientStop { position: 0; color: "#5a5d68" } GradientStop { position: 1; color: "#202127" } } }
            Rectangle { anchors.centerIn: parent; width: 23 * mc.k; height: width; radius: width / 2; color: "#0b0c12"; border.width: 1.6 * mc.k; border.color: "#51cf66" }
            Rectangle { anchors.centerIn: parent; width: 15 * mc.k; height: width; radius: width / 2
                gradient: Gradient { GradientStop { position: 0; color: "#4c6ef5" } GradientStop { position: 0.6; color: "#1b1f4a" } GradientStop { position: 1; color: "#7048e8" } } }
            Rectangle { anchors.centerIn: parent; width: 6 * mc.k; height: width; radius: width / 2; color: "#05060a" }
            Rectangle { x: 9 * mc.k; y: 8 * mc.k; width: 5 * mc.k; height: 4 * mc.k; radius: 2 * mc.k; color: "#d0ffffff"; rotation: -30 } }
        MicBadge { visible: mc.face === "who" && !mc.cam; width: 26 * mc.k }
        T { objectName: "micCamApp"; visible: mc.face === "who"; text: mc.who; font.pixelSize: 15 * mc.k }
        Row { objectName: "micBars"; visible: mc.face === "who" && mc.mic; spacing: 2 * mc.k; height: parent.height
            Repeater { model: 6
                Rectangle { required property int index
                    width: 3 * mc.k; radius: width / 2; anchors.verticalCenter: parent.verticalCenter; height: R.micBar(mc.step, index, mc.muted) * mc.k
                    gradient: Gradient { GradientStop { position: 0; color: mc.muted ? "#8f93a0" : mc.cam ? "#8ce99a" : "#ffc078" } GradientStop { position: 1; color: mc.muted ? "#5c5f6a" : mc.cam ? "#12b886" : "#f76707" } } } } }

        // capsule: the app in tinted glass, a live dot, an icon for each
        Rectangle { id: caps; objectName: "micCamCapsule"; visible: mc.face === "capsule"; anchors.verticalCenter: parent.verticalCenter
            readonly property color tint: mc.cam ? "#51cf66" : mc.muted ? "#8f93a0" : "#ff922b"
            height: 28 * mc.k; radius: height / 2; width: capsRow.implicitWidth + 22 * mc.k
            border.width: 1; border.color: Qt.alpha(caps.tint, 0.38)
            gradient: Gradient { GradientStop { position: 0; color: Qt.alpha(caps.tint, 0.3) } GradientStop { position: 1; color: Qt.alpha(caps.tint, 0.1) } }
            Row { id: capsRow; anchors.centerIn: parent; height: parent.height; spacing: 7 * mc.k
                Rectangle { width: 8 * mc.k; height: width; radius: width / 2; color: caps.tint; anchors.verticalCenter: parent.verticalCenter }
                T { text: mc.who; font.pixelSize: 13 * mc.k }
                G { visible: mc.cam; text: "\u{f0567}"; color: mc.camInk }
                G { objectName: "capsuleMic"; visible: mc.mic; text: mc.micGlyph; color: mc.micInk } } }

        // mute: the app and a key that mutes the microphone
        G { visible: mc.face === "mute"; text: mc.cam ? "\u{f0567}" : mc.micGlyph; font.pixelSize: 18 * mc.k; color: mc.cam ? "#69db7c" : mc.micInk }
        T { visible: mc.face === "mute"; text: mc.who }
        Rectangle { id: muteKey; objectName: "micMute"; visible: mc.face === "mute" && mc.mic; anchors.verticalCenter: parent.verticalCenter
            height: 26 * mc.k; radius: height / 2; width: muteRow.implicitWidth + 22 * mc.k
            readonly property color keyHi: mc.muted ? "#5c5f6a" : "#ffa94d"
            readonly property color keyLo: mc.muted ? "#43464f" : "#f76707"
            gradient: Gradient { GradientStop { position: 0; color: mh.hovered ? Qt.lighter(muteKey.keyHi, 1.12) : muteKey.keyHi } GradientStop { position: 1; color: mh.hovered ? Qt.lighter(muteKey.keyLo, 1.12) : muteKey.keyLo } }
            HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor }
            Row { id: muteRow; anchors.centerIn: parent; height: parent.height; spacing: 5 * mc.k
                G { text: mc.muted ? "\u{f036c}" : "\u{f036d}"; font.pixelSize: 14 * mc.k; color: "white" }
                T { objectName: "micMuteText"; text: mc.muted ? "Unmute" : "Mute"; font.pixelSize: 13 * mc.k; font.weight: Font.Bold; color: "white" } } }
    }
}
