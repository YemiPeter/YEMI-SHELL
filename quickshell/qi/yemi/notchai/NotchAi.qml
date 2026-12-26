// YEMI-Shell: the island's AI page (owner, 2026-12-26), in place of rosa's AI stats: Claude's 5-hour and weekly
// limits (the file Claude Code's status line saves, as the Home card) and the owner's coding agents (Claude Code,
// OpenCode, Kilo, Goose, Amp; scripts/agent-sessions.py reads them, read only, every 20 s while the page shows).
// Three looks, all built, one shown (Flags.islandAiLook; a Settings switch comes later): A "sessions" (default),
// B "agents", C "today". Above them, a row of agent buttons: All, then each agent on the machine; a pick shows only
// that agent (Flags.islandAiAgent, kept). Words and sums in notchai.js.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchai.js" as A

Item {
    id: ai
    objectName: "notchAi"
    property real u: 1
    readonly property var wantSize: A.size(u)
    readonly property string look: A.normLook(QsSingletons.Flags.islandAiLook)
    readonly property color accent: QsSingletons.Theme.vermLit
    property double now: Date.now()
    property var tools: []
    property var raw: []
    readonly property var sessions: A.withRunning(raw, tools, now)
    // the picked agent ("" = All), and what it shows
    readonly property string agent: A.normAgent(QsSingletons.Flags.islandAiAgent, tools)
    readonly property var shown: A.forAgent(sessions, agent)
    readonly property var shownRaw: A.forAgent(raw, agent)
    function pick(key) { QsSingletons.Flags.islandAiAgent = key }
    readonly property var usage: A.usage(usageData, now)
    property var usageData: null
    property bool loaded: false
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    // Claude's limits: the file scripts/claude-usage-statusline.sh saves
    FileView {
        id: usageReader
        path: (Quickshell.env("XDG_CACHE_HOME") || (Quickshell.env("HOME") + "/.cache")) + "/yemi-shell/claude-usage.json"
        watchChanges: true; blockLoading: false; printErrors: false
        onFileChanged: reload()
        onLoaded: { try { ai.usageData = JSON.parse(text()) } catch (e) { ai.usageData = null } }
    }
    // the agents, read only
    Process {
        id: reader
        command: ["python3", Quickshell.shellDir + "/scripts/agent-sessions.py"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { var d = JSON.parse(this.text); ai.tools = d.tools || []; ai.raw = d.sessions || []; ai.loaded = true } catch (e) {}
            }
        }
    }
    function refresh() { now = Date.now(); if (!reader.running) reader.running = true }
    Timer { interval: 20000; running: ai.visible; repeat: true; triggeredOnStart: true; onTriggered: ai.refresh() }
    Timer { interval: 30000; running: ai.visible; repeat: true; onTriggered: ai.now = Date.now() }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * ai.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * ai.u }
    component Live: Rectangle { width: 8 * ai.u; height: width; radius: width / 2; color: "#40c057" }
    component ToolIcon: Item {
        id: ti
        property string key: ""; property real s: 26
        width: s * ai.u; height: width
        RectangularShadow { anchors.fill: parent; radius: width * 0.28; offset.y: 2; blur: 7; color: ST.C.shadowSoft }
        Rectangle { anchors.fill: parent; radius: width * 0.28; border.width: 1; border.color: "#33ffffff"
            gradient: Gradient { GradientStop { position: 0; color: A.tool(ti.key).tint[0] } GradientStop { position: 1; color: A.tool(ti.key).tint[1] } } }
        Text { anchors.centerIn: parent; text: A.tool(ti.key).letter; color: "white"; font.pixelSize: parent.width * 0.5; font.weight: Font.Bold }
    }
    component Ring: Item {
        id: ring
        property real v: 0; property real s: 110; property real w: 10
        width: s * ai.u; height: width
        readonly property real r: width / 2 - w * ai.u / 2
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: QsSingletons.IslandTint.track; strokeWidth: ring.w * ai.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 } }
            ShapePath { strokeColor: A.CLAUDE; strokeWidth: ring.w * ai.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.r; radiusY: ring.r; startAngle: -90; sweepAngle: 360 * Math.max(0, Math.min(1, ring.v)) } } }
    }
    component Bar: Item {
        id: bar
        property real v: 0
        height: 6 * ai.u
        Rectangle { anchors.fill: parent; radius: height / 2; color: QsSingletons.IslandTint.track }
        Rectangle { width: parent.width * Math.max(0, Math.min(1, bar.v)); height: parent.height; radius: height / 2; color: A.CLAUDE }
    }
    component ClaudeHead: Row {
        spacing: 6 * ai.u
        Text { text: "\u{f0ae2}"; font.family: ST.ICON_FONT; font.pixelSize: 15 * ai.u; color: A.CLAUDE; anchors.verticalCenter: parent.verticalCenter }
        T { text: "Claude"; color: "white"; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
    }
    // the Claude card: the 5-hour ring, its reset, the week bar (A and C)
    component ClaudeCard: NW.LiftCard {
        objectName: "aiClaude"
        u: ai.u
        Item { x: 14 * ai.u; y: 12 * ai.u; width: parent.width - 28 * ai.u; height: parent.height - 24 * ai.u
            ClaudeHead {}
            Ring { id: bigRing; y: 28 * ai.u; anchors.horizontalCenter: parent.horizontalCenter; v: ai.usage.session / 100; s: 112; w: 11 }
            Column { anchors.centerIn: bigRing
                T { objectName: "aiSession"; anchors.horizontalCenter: parent.horizontalCenter; text: ai.usage.known ? ai.usage.session + "%" : "—"; font.pixelSize: ST.T.d1 * ai.u; font.weight: Font.DemiBold }
                Dim { anchors.horizontalCenter: parent.horizontalCenter; text: "5-hour limit"; font.pixelSize: ST.T.xs * ai.u } }
            Dim { y: 150 * ai.u; width: parent.width; text: ai.usage.sessionLine; color: A.CLAUDE }
            Row { y: 174 * ai.u; spacing: 8 * ai.u
                Dim { text: "Week"; anchors.verticalCenter: parent.verticalCenter }
                Bar { width: 120 * ai.u; v: ai.usage.week / 100; anchors.verticalCenter: parent.verticalCenter }
                Dim { text: ai.usage.week + "%"; anchors.verticalCenter: parent.verticalCenter } }
            Dim { anchors.bottom: parent.bottom; width: parent.width; text: ai.usage.weekLine }
        }
    }
    // one session row: agent, title, where and which model, tokens, when (running ones lit)
    component SessionRow: Rectangle {
        id: row
        property var s: ({})
        property bool compact: false
        height: (compact ? 40 : 42) * ai.u; radius: ST.R.well * ai.u
        color: compact ? "transparent" : (s.running ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.well)
        ToolIcon { x: (compact ? 0 : 8) * ai.u; anchors.verticalCenter: parent.verticalCenter; key: row.s.tool || ""; s: row.compact ? 24 : 26 }
        Column {
            x: (compact ? 32 : 44) * ai.u; anchors.verticalCenter: parent.verticalCenter
            width: parent.width - x - (compact ? 50 : 120) * ai.u
            T { width: parent.width; text: row.s.title || ""; font.weight: Font.DemiBold; font.pixelSize: (row.compact ? ST.T.sm : ST.T.md) * ai.u }
            Dim { width: parent.width; font.pixelSize: ST.T.xs * ai.u
                  text: [A.tool(row.s.tool).name, row.s.folder, row.compact ? "" : row.s.model].filter(x => !!x).join("  ·  ") }
        }
        Dim { visible: !row.compact && (row.s.tokens || 0) > 0; anchors.right: parent.right; anchors.rightMargin: 62 * ai.u; anchors.verticalCenter: parent.verticalCenter
              text: A.tokens(row.s.tokens) + " tokens"; font.pixelSize: ST.T.xs * ai.u }
        Row { anchors.right: parent.right; anchors.rightMargin: (row.compact ? 0 : 10) * ai.u; anchors.verticalCenter: parent.verticalCenter; spacing: 5 * ai.u
            Live { visible: !!row.s.running; anchors.verticalCenter: parent.verticalCenter }
            Dim { text: A.ago(row.s.updated, ai.now); color: row.s.running ? "#d3f9d8" : ST.C.textDim; font.pixelSize: (row.compact ? ST.T.xs : ST.T.sm) * ai.u } }
    }
    component Empty: Dim { text: !ai.loaded ? "Reading your agents…" : ai.agent === "amp" ? "Amp keeps its sessions online"
                                 : ai.agent ? "No " + A.tool(ai.agent).name + " sessions yet" : "No agent sessions yet"; font.pixelSize: ST.T.lg * ai.u }
    // the left card for an agent other than Claude: running, today's numbers, its latest session
    component AgentCard: NW.LiftCard {
        objectName: "aiAgentCard"
        u: ai.u
        readonly property var c: A.agentCard(ai.tools, ai.raw, ai.agent, ai.now)
        Item { x: 14 * ai.u; y: 14 * ai.u; width: parent.width - 28 * ai.u; height: parent.height - 28 * ai.u
            ToolIcon { id: big; key: ai.agent; s: 44 }
            Column { x: big.width + 12 * ai.u; anchors.verticalCenter: big.verticalCenter; width: parent.width - x
                T { objectName: "aiAgentName"; width: parent.width; text: c.name; font.pixelSize: ST.T.xl * ai.u; font.weight: Font.DemiBold }
                Row { spacing: 5 * ai.u
                    Live { visible: c.running > 0; anchors.verticalCenter: parent.verticalCenter }
                    Dim { text: c.running > 0 ? c.running + " running" : "Idle"; color: c.running > 0 ? "#d3f9d8" : ST.C.textDim } } }
            Column { y: 70 * ai.u; width: parent.width; spacing: 8 * ai.u
                Repeater {
                    model: [["Sessions today", String(c.sessionsToday)], ["Tokens today", A.tokens(c.tokensToday)],
                            ["Cost today", c.cost === null ? "—" : A.money(c.cost)]]
                    Item { required property var modelData; width: parent.width; height: 18 * ai.u
                        Dim { text: modelData[0]; font.pixelSize: ST.T.md * ai.u; anchors.verticalCenter: parent.verticalCenter }
                        T { anchors.right: parent.right; text: modelData[1]; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
                }
            }
            Dim { anchors.bottom: lastLine.top; width: parent.width; text: "Latest"; font.pixelSize: ST.T.xs * ai.u; color: ST.C.textFaint }
            T { id: lastLine; anchors.bottom: parent.bottom; width: parent.width; font.pixelSize: ST.T.sm * ai.u
                text: c.latest ? c.latest.title + "  ·  " + A.ago(c.latest.updated, ai.now) : c.online ? "Sessions live online" : "No sessions yet" }
        }
    }
    Component { id: claudeLeft; ClaudeCard {} }
    Component { id: agentLeft; AgentCard {} }

    // the agent row: All, then every agent on the machine
    Row {
        objectName: "aiAgentRow"
        height: A.CHIPS_H * ai.u; spacing: 6 * ai.u
        Repeater {
            model: A.chips(ai.tools)
            Item {
                id: chip
                required property var modelData
                readonly property bool on: ai.agent === modelData.key
                objectName: "aiChip-" + (modelData.key || "all")
                width: chipRow.implicitWidth + 20 * ai.u; height: parent.height
                RectangularShadow { anchors.fill: parent; radius: height / 2; offset.y: 2; blur: 6; color: ST.C.shadowSoft }
                Rectangle { anchors.fill: parent; radius: height / 2; color: chip.on ? ST.C.text : hov.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill }
                Row { id: chipRow; anchors.centerIn: parent; spacing: 6 * ai.u
                    ToolIcon { visible: !!chip.modelData.key; key: chip.modelData.key; s: 16; anchors.verticalCenter: parent.verticalCenter }
                    T { text: chip.modelData.name; font.pixelSize: ST.T.sm * ai.u; font.weight: Font.DemiBold; color: chip.on ? ST.C.ink : ST.C.text
                        anchors.verticalCenter: parent.verticalCenter } }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: ai.pick(chip.modelData.key) }
            }
        }
    }

    Loader {
        y: (A.CHIPS_H + A.CHIPS_GAP) * ai.u; width: parent.width; height: parent.height - y
        sourceComponent: ai.look === "agents" ? agentsLook : ai.look === "today" ? todayLook : sessionsLook
    }

    // ── A: Claude + every agent's sessions (default) ──────────────
    Component { id: sessionsLook; Item {
        objectName: "aiLook-sessions"
        Loader { width: 250 * ai.u; height: parent.height; sourceComponent: A.showsClaude(ai.agent) ? claudeLeft : agentLeft }
        NW.LiftCard {
            objectName: "aiSessions"
            u: ai.u; x: 260 * ai.u; width: parent.width - x; height: parent.height
            Item { x: 12 * ai.u; y: 12 * ai.u; width: parent.width - 24 * ai.u; height: parent.height - 24 * ai.u
                Row { spacing: 6 * ai.u
                    Dim { text: ai.agent ? A.tool(ai.agent).name + " sessions" : "Agent sessions"; font.pixelSize: ST.T.md * ai.u; anchors.verticalCenter: parent.verticalCenter }
                    Live { visible: A.runningCount(ai.tools, ai.agent) > 0; anchors.verticalCenter: parent.verticalCenter }
                    Dim { visible: A.runningCount(ai.tools, ai.agent) > 0; text: A.runningCount(ai.tools, ai.agent) + " running"; anchors.verticalCenter: parent.verticalCenter } }
                ListView {
                    id: list
                    objectName: "aiSessionList"
                    y: 24 * ai.u; width: parent.width; height: parent.height - y
                    clip: true; spacing: 3 * ai.u; boundsBehavior: Flickable.StopAtBounds
                    model: ai.shown
                    delegate: SessionRow { required property var modelData; width: list.width; s: modelData }
                    Empty { anchors.centerIn: parent; visible: list.count === 0 }
                }
            }
        }
    } }

    // ── B: a Claude strip + one card per agent ────────────────────
    Component { id: agentsLook; Item {
        objectName: "aiLook-agents"
        NW.LiftCard {
            u: ai.u; width: parent.width; height: 88 * ai.u
            Item { x: 14 * ai.u; y: 0; width: parent.width - 28 * ai.u; height: parent.height
                ClaudeHead { anchors.verticalCenter: parent.verticalCenter }
                Ring { x: 92 * ai.u; anchors.verticalCenter: parent.verticalCenter; v: ai.usage.session / 100; s: 56; w: 7 }
                Column { x: 160 * ai.u; anchors.verticalCenter: parent.verticalCenter
                    T { text: ai.usage.known ? ai.usage.session + "% of the 5-hour limit" : "No usage yet"; font.pixelSize: ST.T.xl * ai.u; font.weight: Font.DemiBold }
                    Dim { text: ai.usage.sessionLine; color: A.CLAUDE } }
                Column { x: 430 * ai.u; anchors.verticalCenter: parent.verticalCenter; spacing: 6 * ai.u
                    Row { spacing: 8 * ai.u
                        Dim { text: "Week"; width: 34 * ai.u; anchors.verticalCenter: parent.verticalCenter }
                        Bar { width: 200 * ai.u; v: ai.usage.week / 100; anchors.verticalCenter: parent.verticalCenter }
                        Dim { text: ai.usage.week + "%"; anchors.verticalCenter: parent.verticalCenter } }
                    Dim { text: ai.usage.weekLine } }
            }
        }
        Row {
            objectName: "aiAgentCards"
            y: 98 * ai.u; spacing: 10 * ai.u
            readonly property var cards: A.toolCards(ai.tools, ai.raw, ai.now)
            readonly property real cardW: cards.length ? (parent.width - (cards.length - 1) * spacing) / cards.length : 0
            Repeater {
                model: parent.cards
                NW.LiftCard {
                    required property var modelData
                    u: ai.u; width: parent.cardW; height: 158 * ai.u
                    objectName: "aiAgentCard-" + modelData.key
                    opacity: !ai.agent || ai.agent === modelData.key ? 1 : 0.55
                    Rectangle { visible: ai.agent === modelData.key || modelData.running > 0; anchors.fill: parent; radius: ST.R.card * ai.u; color: "transparent"
                                border.width: ai.agent === modelData.key ? 3 : 2; border.color: ai.agent === modelData.key ? ST.C.text : ai.accent }
                    TapHandler { onTapped: ai.pick(ai.agent === modelData.key ? "" : modelData.key) }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    Item { x: 12 * ai.u; y: 12 * ai.u; width: parent.width - 24 * ai.u; height: parent.height - 24 * ai.u
                        ToolIcon { key: modelData.key; s: 30 }
                        Row { anchors.right: parent.right; spacing: 5 * ai.u; visible: modelData.running > 0
                            Live { anchors.verticalCenter: parent.verticalCenter }
                            Dim { text: "running"; color: "#d3f9d8"; anchors.verticalCenter: parent.verticalCenter } }
                        T { y: 40 * ai.u; width: parent.width; text: modelData.name; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * ai.u }
                        T { y: 60 * ai.u; text: modelData.running > 0 ? modelData.running + " running" : "Idle"; font.pixelSize: ST.T.d1 * 0.8 * ai.u; font.weight: Font.DemiBold
                            color: modelData.running > 0 ? ST.C.text : ST.C.textFaint }
                        Dim { anchors.bottom: parent.bottom; anchors.bottomMargin: 16 * ai.u; width: parent.width; font.pixelSize: ST.T.xs * ai.u
                              text: modelData.latest ? modelData.latest.title : (modelData.key === "amp" ? "Sessions live online" : "No sessions yet") }
                        Dim { anchors.bottom: parent.bottom; width: parent.width; font.pixelSize: ST.T.xs * ai.u; color: ST.C.textFaint
                              text: modelData.latest ? A.tokens(modelData.tokensToday) + " tokens today  ·  " + A.ago(modelData.latest.updated, ai.now) : "" }
                    }
                }
            }
        }
    } }

    // ── C: Claude + today's numbers + the latest sessions ─────────
    Component { id: todayLook; Item {
        objectName: "aiLook-today"
        readonly property var day: A.today(ai.shownRaw, ai.now)
        Loader { width: 220 * ai.u; height: parent.height; sourceComponent: A.showsClaude(ai.agent) ? claudeLeft : agentLeft }
        Repeater {
            model: [
                { glyph: "\u{f040a}", title: "Running now", big: String(A.runningCount(ai.tools, ai.agent)), line: (ai.agent ? (A.runningCount(ai.tools, ai.agent) ? A.tool(ai.agent).name : "") : A.runningNames(ai.tools)) || "Nothing running" },
                { glyph: "\u{f0674}", title: "Tokens today", big: A.tokens(parent.day.tokens), line: ai.agent ? "in " + A.tool(ai.agent).name : "across " + parent.day.tools + (parent.day.tools === 1 ? " agent" : " agents") },
                { glyph: "\u{f0150}", title: "Sessions today", big: String(parent.day.sessions), line: parent.day.busiest ? "most in " + parent.day.busiest : "none yet" },
                { glyph: "\u{f01c1}", title: "Cost today", big: parent.day.cost === null ? "—" : A.money(parent.day.cost), line: "where agents report it" }
            ]
            NW.LiftCard {
                required property var modelData; required property int index
                objectName: "aiTile-" + index
                u: ai.u; x: (230 + (index % 2) * 140) * ai.u; y: Math.floor(index / 2) * 133 * ai.u
                width: 130 * ai.u; height: 123 * ai.u
                Item { x: 12 * ai.u; y: 12 * ai.u; width: parent.width - 24 * ai.u; height: parent.height - 24 * ai.u
                    Row { spacing: 5 * ai.u
                        Text { text: modelData.glyph; font.family: ST.ICON_FONT; font.pixelSize: 14 * ai.u; color: ai.accent; anchors.verticalCenter: parent.verticalCenter }
                        Dim { text: modelData.title; anchors.verticalCenter: parent.verticalCenter } }
                    T { y: 28 * ai.u; text: modelData.big; font.pixelSize: ST.T.d1 * ai.u; font.weight: Font.DemiBold }
                    Dim { anchors.bottom: parent.bottom; width: parent.width; text: modelData.line; font.pixelSize: ST.T.xs * ai.u }
                }
            }
        }
        NW.LiftCard {
            u: ai.u; x: 510 * ai.u; width: parent.width - x; height: parent.height
            Item { x: 12 * ai.u; y: 12 * ai.u; width: parent.width - 24 * ai.u; height: parent.height - 24 * ai.u
                Dim { text: "Latest sessions" }
                ListView {
                    id: latest
                    y: 20 * ai.u; width: parent.width; height: parent.height - y
                    clip: true; spacing: 2 * ai.u; boundsBehavior: Flickable.StopAtBounds
                    model: ai.shown
                    delegate: SessionRow { required property var modelData; width: latest.width; s: modelData; compact: true }
                    Empty { anchors.centerIn: parent; visible: latest.count === 0 }
                }
            }
        }
    } }
}
