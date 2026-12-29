// YEMI-Shell: music on the closed island (tune.js). It covers the closed island while it is there; the island's outline grows by `grow`.
//   playing  a song plays; free: the island has nothing more important on it; script: the bot still reacts to the music (Settings, Bot)
//   wide     the dashboard, the search or a large card is open: it waits under it, as it was
//   rest     the closed island's own bot (../notchbot ClosedBot): where it starts from and what it comes back to
import QtQuick
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "../islandstyle.js" as ST
import "../notchbot" as Bot
import "../notchbot/bot.js" as B
import "tune.js" as M

Item {
    id: nm
    property bool playing: false
    property bool there: true                 // there is a player
    property bool free: true
    property bool script: false
    property bool ready: true                 // the island is on the screen
    property bool wide: false
    property bool held: false                 // the pointer is on it: it stays open
    property bool lively: true                // somebody can see the bars dance
    property bool still: false                // reduce motion
    property real notch: 1
    property real h: 36
    property string title: ""
    property string artist: ""
    property string art: ""
    property color tint: QsSingletons.Look.accent
    property bool canNext: true
    property Item rest: null
    property bool restShown: false
    signal toggled()
    signal skipped()

    property bool up: false
    property bool going: false
    property bool bot: false                  // the bot was there, or will be there again
    property string mood: "calm"
    property real p: 0                        // 0 the bot, 1 the music
    property real s: 0                        // opening and closing, seconds
    property real c: 0
    property real keep: 1                     // to 0 when something else takes the island
    property real swap: 1                     // 0 the song before, 1 this one
    property var cur: ({ title: "", artist: "", art: "" })
    property var old: cur
    property string said: ""                  // the song it opened for last
    property bool news: false                 // the music just started and has not said so yet: only then it opens (owner, 2026-12-29)
    property real endedAt: 0                  // when the music left the island
    property real alive: playing ? 1 : 0
    Behavior on alive { enabled: !nm.still; NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

    readonly property bool mine: free && (up || !script)
    readonly property real o: M.open(s, c)
    readonly property real grow: up ? o * (wide ? 1 : keep) : 0
    readonly property bool hides: up && keep === 1 && free     // the closed island under it
    readonly property bool opened: up && s > 0 && c === 0
    readonly property color tone: { const l = M.readable(tint.r, tint.g, tint.b); return Qt.rgba(l[0], l[1], l[2], 1) }
    readonly property var at: M.place(notch, o, width, height, h)
    readonly property real k: h / 36
    visible: up && opacity > 0.01

    onPlayingChanged: Qt.callLater(turn)
    onMineChanged: Qt.callLater(turn)
    onReadyChanged: Qt.callLater(turn)
    onThereChanged: Qt.callLater(turn)
    onRestShownChanged: if (going && p === 0) bot = restShown
    function live() { return { title: title, artist: artist, art: art } }
    function turn() {
        if (!ready) return end();
        if (!up) { if (playing && mine) begin(); return }
        if (playing) { linger.stop(); if (going) { leave.stop(); going = false; bot = false; if (still) p = 1; else enter.restart() } }
        else if (!there) go();
        else if (!going && !linger.running) linger.restart();
        if (mine) { fade.stop(); if (keep < 1) { fade.to = 1; still ? keep = 1 : fade.start() }
            if (s > 0 && c === 0 && !wide && !hold.running) { hold.interval = 1200; hold.restart() } }      // it was covered for a blink only
        else if (keep > 0) { hold.stop(); fade.to = 0; still ? keep = 0 : fade.restart() }
        say();
    }
    function begin() {
        cur = live(); old = cur; swap = 1; keep = 1; s = 0; c = 0; going = false; up = true; news = M.starts(Date.now() - endedAt);
        bot = !!rest && rest.opacity > 0.5; mood = rest ? rest.mood : "calm";
        if (still || wide) { p = 1; bot = false } else { p = 0; enter.restart() }
        say();
    }
    function say() {                          // what plays, once, when the music starts; the songs after it only swap (one that began under the dashboard is no news)
        if (!news || !playing || !mine || !M.word(cur.title)) return;
        const again = said === M.name(cur); news = false; said = M.name(cur); if (wide || again) return;
        shut.stop(); hold.interval = M.SAY; hold.restart();
        if (still) { s = M.FULL; c = 0 } else if (s > 0) { back.restart(); openUp.restart() } else { c = 0; openUp.restart() }
    }
    function close() { hold.stop(); if (s === 0) return; if (still) { s = 0; c = 0 } else { openUp.stop(); back.stop(); shut.restart() } }
    function go() { if (going) return; going = true; linger.stop(); close(); if (still || keep < 1) end(); else { enter.stop(); leave.restart() } }
    function end() {
        for (const a of [enter, leave, openUp, back, shut, fade, swapping]) a.stop();
        if (up) endedAt = Date.now();
        hold.stop(); linger.stop(); up = false; going = false; p = 0; s = 0; c = 0; keep = 1; swap = 1; bot = false;
        if (playing && ready) Qt.callLater(turn);
    }
    onKeepChanged: if (keep === 0) { openUp.stop(); shut.stop(); back.stop(); s = 0; c = 0; if (!playing) end(); else if (p < 1) { enter.stop(); p = 1; bot = false } }
    onWideChanged: if (wide) { hold.stop(); under.restart() } else { under.stop(); if (s > 0) { hold.interval = 1200; hold.restart() } }

    readonly property string told: [title, artist, art].join("\n")
    onToldChanged: settle.restart()
    Timer { id: settle; interval: M.SETTLE
        onTriggered: {
            if (!nm.up) return;
            const now = nm.live(), how = M.change(nm.cur, now);
            if (how === "") return;
            if (how === "next" && !nm.still && !nm.wide) { swapping.stop(); nm.old = nm.cur; nm.swap = 0; nm.cur = now; swapping.start() } else { nm.cur = now; if (how === "next") nm.old = now }
            if (how === "same" && nm.said !== "" && M.word(nm.cur.title) === nm.said.split("\n")[0]) nm.said = M.name(nm.cur);
            if (how === "next" && nm.opened && hold.running) { hold.interval = Math.max(hold.interval, 3000); hold.restart() }   // next pressed on the open island: time to read it
            nm.say();
        } }
    Timer { id: hold; onTriggered: if (nm.held) { interval = 1200; restart() } else nm.close() }
    Timer { id: linger; interval: M.REST; onTriggered: if (nm.held && nm.opened) restart(); else nm.go() }
    Timer { id: under; interval: 700; onTriggered: { for (const a of [openUp, back, shut]) a.stop(); nm.s = 0; nm.c = 0 } }   // the dashboard covers it by now

    SequentialAnimation { id: enter
        ScriptAction { script: if (nm.bot) nm.mood = "calm" }
        PauseAnimation { duration: nm.bot && nm.p === 0 ? M.BLINK : 0 }
        NumberAnimation { target: nm; property: "p"; to: 1; duration: M.IN * (1 - nm.p) } }
    SequentialAnimation { id: leave
        PauseAnimation { duration: nm.s > 0 ? M.SHUT * 1000 : 0 }
        ScriptAction { script: { nm.bot = nm.restShown; nm.mood = "calm" } }
        NumberAnimation { target: nm; property: "p"; to: 0; duration: M.OUT }
        ScriptAction { script: nm.mood = "happy" }
        PauseAnimation { duration: nm.bot ? M.GLAD : 0 }
        ScriptAction { script: if (nm.rest) nm.mood = nm.rest.mood }
        PauseAnimation { duration: nm.bot ? M.BLINK : 0 }
        ScriptAction { script: Qt.callLater(nm.end) } }
    SequentialAnimation { id: openUp
        PauseAnimation { duration: nm.s === 0 && nm.p < 1 ? 450 + (nm.bot ? M.BLINK : 0) : 0 }
        NumberAnimation { target: nm; property: "s"; to: M.FULL; duration: (M.FULL - nm.s) * 1000 } }
    NumberAnimation { id: back; target: nm; property: "c"; to: 0; duration: 250 }
    NumberAnimation { id: shut; target: nm; property: "c"; to: M.SHUT; duration: M.SHUT * 1000; onFinished: { nm.s = 0; nm.c = 0 } }
    NumberAnimation { id: fade; target: nm; property: "keep"; duration: 180; easing.type: Easing.OutCubic }
    NumberAnimation { id: swapping; target: nm; property: "swap"; from: 0; to: 1; duration: M.SWAP; easing.type: Easing.InOutCubic; onFinished: nm.old = nm.cur }

    // which key a point of the window is on; pressed there, it does it
    function press(scene) {
        if (!opened || M.key(s, c, 1) < 0.5) return false;
        const q = mapFromItem(null, scene.x, scene.y), i = M.hit(at.keys, q.x, q.y);
        if (i === 0) { pause.press(); toggled() } else if (i === 1 && canNext) { skip.press(); skipped() }
        if (i >= 0 && hold.running) { hold.interval = M.SAY; hold.restart() }
        return i >= 0;
    }

    // ── the cover, at the left ──
    component Art: Item {
        property var song
        width: frame.width; height: frame.height
        Rectangle { anchors.fill: parent; color: Qt.tint("#1c1c1f", Qt.alpha(nm.tone, 0.35)); visible: img.status !== Image.Ready }
        Text { anchors.centerIn: parent; visible: img.status !== Image.Ready; text: "\u{f075a}"; font.family: ST.ICON_FONT; font.pixelSize: parent.height * 0.55; color: "white" }
        Image { id: img; anchors.fill: parent; source: song.art; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; mipmap: true; sourceSize: Qt.size(200 * Screen.devicePixelRatio, 200 * Screen.devicePixelRatio) }
    }
    ClippingRectangle {
        id: frame
        objectName: "musicCover"
        readonly property real come: M.cover(nm.p, nm.going)
        width: nm.at.cover.s; height: width; radius: width * 0.28
        x: M.mix(-width - 6 * nm.k, nm.at.cover.x, come); y: nm.at.cover.y
        rotation: -200 * (1 - come)
        visible: come > 0; color: "transparent"; antialiasing: true
        Art { song: nm.old; x: -width * nm.swap; visible: nm.swap < 1 }
        Art { objectName: "musicArt"; song: nm.cur; x: width * (1 - nm.swap) }
    }

    // ── the bot, whose eyes are two of the bars, at the right ──
    Item {
        id: ends
        readonly property real mid: B.place(nm.notch, nm.width, nm.h)
        readonly property real mine: M.bars(nm.p)
        readonly property real row: M.mix(nm.height / 2, nm.h / 2, nm.notch)
        opacity: 1 - M.cl((1 - nm.notch) * nm.o * 2.4)        // the capsule has one row: open, the keys stand there
        visible: opacity > 0
        Bot.BotFace {
            visible: nm.bot && opacity > 0; opacity: 1 - M.cl(ends.mine / 0.15)
            unit: nm.h / B.TALL; width: implicitWidth; height: implicitHeight
            moving: !nm.still && nm.up; mood: nm.mood
            x: ends.mid - width / 2; y: ends.row - height / 2
        }
        Repeater { model: 5
            Rectangle {
                required property int index
                objectName: "musicBar" + index
                readonly property bool eye: nm.bot && (index === 1 || index === 3)
                readonly property real p: ends.mine
                readonly property real tall: M.mix(2.7, 4 + 9.5 * M.dance(index, beat.t), nm.alive)
                visible: p > 0
                width: M.mix(eye ? 4.9 : 2.7, 2.7, p) * nm.k; height: M.mix(eye ? 8.1 : 2.7, tall, p) * nm.k; radius: width / 2
                opacity: eye ? 1 : p
                color: Qt.tint(QsSingletons.Look.text, Qt.alpha(nm.tone, p))
                x: ends.mid + (index - 2) * 4.95 * nm.k - width / 2; y: ends.row - (eye ? 2.1 * nm.k * (1 - p) : 0) - height / 2
            } }
    }
    Timer { id: beat; property real t: 0; interval: 40; repeat: true; onTriggered: t += 0.04
        running: nm.visible && nm.lively && !nm.still && !nm.wide && nm.alive > 0 && nm.p > 0 && ends.visible }

    // ── open: the song, and two round keys ──
    Item {
        id: names
        readonly property real there: M.words(nm.s, nm.c)
        visible: there > 0; opacity: there
        x: nm.at.words.x; width: nm.at.words.w; height: 38 * nm.k; y: nm.at.words.m - height / 2 + 5 * nm.k * (1 - there)
        clip: nm.swap < 1
        component Names: Column {
            property var song
            width: names.width; spacing: 2 * nm.k
            Text { objectName: "musicTitle"; width: parent.width; text: M.word(song.title) || "Playing"; textFormat: Text.PlainText; elide: Text.ElideRight; color: QsSingletons.Look.text; font.family: "Inter"; font.pixelSize: 15 * nm.k; font.weight: Font.DemiBold }
            Text { objectName: "musicArtist"; width: parent.width; visible: text !== ""; text: M.word(song.artist); textFormat: Text.PlainText; elide: Text.ElideRight; color: "#98989f"; font.family: "Inter"; font.pixelSize: 12 * nm.k }
        }
        Names { song: nm.old; visible: nm.swap < 0.5; opacity: 1 - 2 * nm.swap; y: (names.height - height) / 2 - 26 * nm.k * nm.swap }
        Names { objectName: "musicNames"; song: nm.cur; opacity: 2 * nm.swap - 1; y: (names.height - height) / 2 + 26 * nm.k * (1 - nm.swap) }
    }
    TuneKey { id: pause; objectName: "musicPause"; glyph: nm.playing ? "pause" : "play"; there: M.key(nm.s, nm.c, 0); visible: there > 0; width: nm.at.keys.s; x: nm.at.keys.x; y: nm.at.keys.m - height / 2 }
    TuneKey { id: skip; objectName: "musicNext"; glyph: "next"; can: nm.canNext; there: M.key(nm.s, nm.c, 1); visible: there > 0; width: nm.at.keys.s; x: nm.at.keys.x + nm.at.keys.s + nm.at.keys.gap; y: nm.at.keys.m - height / 2 }
}
