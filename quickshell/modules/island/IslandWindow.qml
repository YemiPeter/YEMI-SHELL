import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import "services"
import "components"
import "theme"
import "lib/mode.js" as Mode
import "lib/workspace.js" as Ws
import "lib/style.js" as Style
import "lib/dashboard.js" as Dash
import "../../singletons" as QsSingletons

// One island per monitor, anchored top-centre. The window spans the full width
// so the pill can grow, while the input mask limits the pointer to the pill.
PanelWindow {
    id: window

    required property var modelData
    screen: modelData
    // Mac style (FirstIsland.inMenuBar): no strip of its own, drawn at the very top in the menu bar.
    property bool inMenuBar: false
    readonly property real topGap: inMenuBar ? 0 : Theme.topMargin

    // YEMI-Shell runs latto's floating presentation only (the attached-notch
    // bar host was removed): small gap under the top edge, fully rounded.
    // It reserves a strip as tall as the small island (see exclusiveZone).

    anchors {
        top: true
        left: true
        right: true
    }
    // Room for the expanded pill (or the dashboard) plus its shadow.
    implicitHeight: window.topGap + Math.max(Theme.expandedHeight, window.dash ? Dash.size(Theme.u).height : 0) + 48
    // Its own bar strip: windows start below the small island (lib/style.js).
    exclusiveZone: window.inMenuBar ? -1 : Style.islandReserve(Theme.topMargin, Theme.compactHeight, fullscreen)
    // The keyboard only while a field is being typed into (a Wi-Fi password);
    // Hyprland won't hand an "on demand" overlay the keyboard, so it is taken
    // exclusively for that moment and given straight back.
    // The open dashboard takes it too, for Esc (a click outside closes it, see dashGrab).
    WlrLayershell.keyboardFocus: IslandState.heldOpen || (window.dash && window.open) ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"
    // "quickshell": the shell's layer-blur rule (hypr/modules/rules.lua) then
    // blurs behind the island's see-through glass fill, as it does for the pill.
    WlrLayershell.namespace: "quickshell"
    WlrLayershell.layer: WlrLayer.Overlay
    // While hidden the island takes no input, so clicks reach the fullscreen app.
    mask: Region {
        item: window.mode === "hidden" ? null : pill
    }

    // `open` follows the pointer with a short delay each way: brushing past
    // does not open the island, and leaving it always closes it.
    property bool open: false

    // A fullscreen window on this monitor hides the island; only notifications
    // bring it back, growing out of a dot and shrinking back into one.
    readonly property var hyprMonitor: Hyprland.monitorFor(modelData)
    readonly property bool fullscreen: Settings.hideInFullscreen === true
        && !!(hyprMonitor && hyprMonitor.activeWorkspace && hyprMonitor.activeWorkspace.hasFullscreen)

    readonly property bool expanded: open
    // The island dashboard (docs/ISLAND-DASHBOARD.md, Flags.islandDashboard): opens on a click, is
    // solid black and fused to the top edge, and closes on a click outside or Esc.
    readonly property bool dash: QsSingletons.Flags.islandDashboard === true
    // Open size follows the page: the media page is a smaller card
    // (lib/mode.js expandedSize). A tab switch while open springs between sizes.
    readonly property var openSize: window.dash ? Dash.size(Theme.u) : Mode.expandedSize(expandedView.activeTab, Theme.u)
    property real openWidth: openSize.width
    property real openHeight: openSize.height
    Behavior on openWidth { enabled: window.expanded; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settleCurve } }
    Behavior on openHeight { enabled: window.expanded; NumberAnimation { duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.settleCurve } }
    readonly property string mode: Mode.islandMode({
        expanded: expanded,
        fullscreen: fullscreen,
        notificationQueued: !!Activities.find("notification"),
        activityKind: Activities.current ? Activities.current.kind : null,
        mediaAlwaysShown: Settings.mediaAlwaysShown,
        playing: Media.playing
    })

    // The notification banner takes the pointer: hovering it pauses it
    // instead of opening the island, so it can be clicked.
    readonly property bool bannerMode: mode === "notification"

    Timer {
        id: openTimer
        interval: Theme.hoverOpenDelay
        onTriggered: window.open = true
    }

    // When a view lets go, close if the pointer has already left. Opening on
    // request (keybind, script) stays open until the pointer passes over the
    // island and leaves, or a close request arrives.
    Connections {
        target: IslandState
        function onHeldOpenChanged() {
            if (!IslandState.heldOpen && !hover.hovered)
                closeTimer.restart();
        }
        function onOpenRequested(tab) {
            if (tab !== "")
                expandedView.selectTab(tab);
            openTimer.stop();
            closeTimer.stop();
            window.open = true;
        }
        function onToggleRequested(tab) {
            if (window.open && expandedView.activeTab === tab) {
                openTimer.stop();
                closeTimer.stop();
                window.open = false;
            } else {
                onOpenRequested(tab);
            }
        }
        function onCloseRequested() {
            openTimer.stop();
            closeTimer.stop();
            window.open = false;
        }
    }

    Timer {
        id: closeTimer
        interval: Theme.hoverCloseDelay
        // A view typing into a field keeps the island open; see IslandState.
        onTriggered: if (!IslandState.heldOpen) window.open = false
    }

    Connections {
        target: hyprMonitor ?? null
        ignoreUnknownSignals: true
        function onActiveWorkspaceChanged() {
            const ws = hyprMonitor ? hyprMonitor.activeWorkspace : null;
            if (!ws) return;
            // A small tick inside the pill, not an alert: the island keeps its
            // size (an alert widened it with a spring for 1.5 s).
            compact.workspaceLabel = Ws.workspaceLabel(ws);
            workspaceTimer.restart();
        }
    }
    Timer {
        id: workspaceTimer
        interval: Ws.holdMs
        onTriggered: compact.workspaceLabel = ""
    }

    RectangularShadow {
        anchors.fill: pill
        radius: pill.radius
        blur: window.expanded ? 36 : 14
        offset.y: window.expanded ? 12 : 3
        color: Qt.rgba(0, 0, 0, window.expanded ? 0.55 : 0.35)
        // Off with glass: Hyprland would blur the shadow into a frosted halo.
        visible: !Settings.glass
        opacity: pill.opacity
        scale: pill.scale
        transformOrigin: Item.Top

        Behavior on blur { NumberAnimation { duration: Theme.expandDuration; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.smoothCurve } }
    }

    Rectangle {
        id: pill

        anchors.top: parent.top
        // 1 while the dashboard is open: up against the top edge, square top corners (the shoulders
        // below round them into the edge), solid black, no border.
        property real flush: 0
        anchors.topMargin: window.topGap * (1 - flush)
        anchors.horizontalCenter: parent.horizontalCenter
        transformOrigin: Item.Top

        width: Theme.idleWidth
        height: Theme.compactHeight
        radius: Theme.compactHeight / 2
        topLeftRadius: radius * (1 - flush)
        topRightRadius: radius * (1 - flush)
        readonly property var blackened: Dash.towardBlack(Theme.island, flush)
        color: Qt.rgba(blackened.r, blackened.g, blackened.b, blackened.a)
        border.color: Qt.rgba(Theme.border.r, Theme.border.g, Theme.border.b, Theme.border.a * (1 - flush))
        border.width: 1
        clip: true

        // 1 while shown; 0 shrinks the dot to nothing as the island hides.
        property real reveal: 1
        // A quick squeeze when the collapsed pill is pressed.
        property real pressScale: tap.pressed && !window.expanded ? 0.95 : 1
        Behavior on pressScale {
            NumberAnimation { duration: 320; easing.type: Easing.BezierSpline; easing.bezierCurve: Theme.springCurve }
        }

        opacity: reveal
        scale: pressScale * (0.3 + 0.7 * reveal)

        state: window.mode
        states: [
            State {
                name: "hidden"
                PropertyChanges {
                    target: pill
                    width: Theme.dotSize
                    height: Theme.dotSize
                    radius: Theme.dotSize / 2
                    reveal: 0
                }
                PropertyChanges { target: compact; opacity: 0; scale: 0.92; blur: Theme.hiddenBlur }
            },
            State {
                name: "idle"
                PropertyChanges { target: pill; width: Theme.idleWidth }
            },
            State {
                name: "media"
                PropertyChanges { target: pill; width: Theme.activityWidth }
            },
            State {
                name: "alert"
                PropertyChanges { target: pill; width: Theme.activityWidth }
            },
            State {
                name: "claude"
                PropertyChanges { target: pill; width: Theme.activityWidth }
            },

            State {
                name: "notification"
                PropertyChanges {
                    target: pill
                    width: Theme.notificationWidth
                    height: Theme.notificationHeight
                    radius: Theme.notificationRadius
                }
                PropertyChanges { target: compact; opacity: 0; scale: 0.92; blur: Theme.hiddenBlur }
                PropertyChanges { target: popup; opacity: 1; scale: 1; blur: 0 }
            },
            State {
                name: "expanded"
                PropertyChanges {
                    target: pill
                    width: window.openWidth
                    height: window.openHeight
                    radius: window.dash ? Dash.px(Dash.RADIUS, Theme.u) : Theme.expandedRadius
                    flush: window.dash ? 1 : 0
                }
                PropertyChanges { target: compact; opacity: 0; scale: 1.08; blur: Theme.hiddenBlur }
                PropertyChanges { target: expandedView; opacity: 1; scale: 1; blur: 0 }
            }
        ]

        transitions: [
            // Into hiding: the content leaves, the island flattens and draws in
            // to a dot, and the dot fades away.
            Transition {
                to: "hidden"
                SequentialAnimation {
                    ParallelAnimation {
                        NumberAnimation {
                            targets: [compact, popup, expandedView]
                            properties: "opacity,scale,blur"
                            duration: 160
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.exitCurve
                        }
                        NumberAnimation {
                            target: pill
                            properties: "height,radius"
                            duration: 300
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.smoothCurve
                        }
                    }
                    NumberAnimation {
                        target: pill
                        property: "width"
                        duration: 360
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.smoothCurve
                    }
                    NumberAnimation {
                        target: pill
                        property: "reveal"
                        duration: 240
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.exitCurve
                    }
                }
            },
            // Out of hiding: a dot pops in, stretches into a pill, then grows
            // to full size while its content sharpens in.
            Transition {
                from: "hidden"
                SequentialAnimation {
                    NumberAnimation {
                        target: pill
                        property: "reveal"
                        duration: 300
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.springCurve
                    }
                    PauseAnimation { duration: 70 }
                    NumberAnimation {
                        target: pill
                        property: "width"
                        duration: 440
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.springCurve
                    }
                    ParallelAnimation {
                        NumberAnimation {
                            target: pill
                            properties: "height,radius"
                            duration: 440
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.springCurve
                        }
                        SequentialAnimation {
                            PauseAnimation { duration: 120 }
                            NumberAnimation {
                                targets: [compact, popup, expandedView]
                                properties: "opacity,scale,blur"
                                duration: 340
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Theme.smoothCurve
                            }
                        }
                    }
                }
            },
            // Open: the pill springs out, the compact row fades away first and
            // the expanded content blooms in once the pill has some room.
            Transition {
                from: "idle,media,alert,notification,claude"
                to: "expanded"
                ParallelAnimation {
                    NumberAnimation {
                        target: pill
                        properties: "width,height,radius,flush"
                        duration: Theme.expandDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.springCurve
                    }
                    NumberAnimation {
                        targets: [compact, popup]
                        properties: "opacity,scale,blur"
                        duration: 160
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.exitCurve
                    }
                    SequentialAnimation {
                        PauseAnimation { duration: 110 }
                        NumberAnimation {
                            target: expandedView
                            properties: "opacity,scale,blur"
                            duration: 400
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.smoothCurve
                        }
                    }
                }
            },
            // Close: content leaves quickly, then the pill settles back.
            Transition {
                from: "expanded"
                to: "idle,media,alert,notification,claude"
                ParallelAnimation {
                    NumberAnimation {
                        target: pill
                        properties: "width,height,radius,flush"
                        duration: Theme.collapseDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.settleCurve
                    }
                    NumberAnimation {
                        target: expandedView
                        properties: "opacity,scale,blur"
                        duration: 140
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.exitCurve
                    }
                    SequentialAnimation {
                        PauseAnimation { duration: 170 }
                        NumberAnimation {
                            targets: [compact, popup]
                            properties: "opacity,scale,blur"
                            duration: 280
                            easing.type: Easing.BezierSpline
                            easing.bezierCurve: Theme.smoothCurve
                        }
                    }
                }
            },
            // Between collapsed modes (idle, media, alert, notification): a
            // springy morph while the compact row and the banner cross-fade.
            Transition {
                ParallelAnimation {
                    NumberAnimation {
                        target: pill
                        properties: "width,height,radius,flush"
                        duration: Theme.morphDuration
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.springCurve
                    }
                    NumberAnimation {
                        targets: [compact, popup]
                        properties: "opacity,scale,blur"
                        duration: 300
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Theme.smoothCurve
                    }
                }
            }
        ]

        HoverHandler {
            id: hover
            onHoveredChanged: {
                // Over a notification banner the pointer pauses it instead of
                // opening the island, so the banner can be clicked.
                if (window.bannerMode) {
                    Activities.hold("notification", hovered);
                    if (hovered)
                        return;
                }
                if (hovered) {
                    closeTimer.stop();
                    if (Settings.hoverToExpand && !window.dash)
                        openTimer.restart();
                } else {
                    openTimer.stop();
                    // The dashboard stays open until a click outside or Esc.
                    if (!(window.dash && window.open))
                        closeTimer.restart();
                }
            }
        }

        // Clicking opens the island (needed when hoverToExpand is off). It does
        // not pin it: leaving with the pointer still closes it.
        TapHandler {
            id: tap
            onTapped: {
                openTimer.stop();
                window.open = true;
            }
        }

        CompactView {
            id: compact
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: Theme.compactHeight
            transformOrigin: Item.Top
            mode: window.mode
            visible: opacity > 0
            enabled: !window.expanded
        }


        NotificationPopup {
            id: popup
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            width: Theme.notificationWidth
            height: Theme.notificationHeight
            transformOrigin: Item.Top
            opacity: 0
            scale: 0.92
            blur: Theme.hiddenBlur
            visible: opacity > 0
            enabled: window.mode === "notification"
            onOpenRequested: {
                Activities.dismiss("notification");
                expandedView.selectTab("notifications");
                window.open = true;
            }
        }

        // Fixed-size content, revealed by the growing pill instead of being
        // squeezed by it.
        ExpandedView {
            id: expandedView
            screenName: window.modelData ? window.modelData.name : ""
            anchors.top: parent.top
            anchors.topMargin: Theme.padding
            anchors.horizontalCenter: parent.horizontalCenter
            width: window.openWidth - 2 * Theme.padding
            height: window.openHeight - 2 * Theme.padding
            transformOrigin: Item.Top
            opacity: 0
            scale: 0.92
            blur: Theme.hiddenBlur
            visible: opacity > 0 && !window.dash
            enabled: window.expanded && !window.dash
        }

        // The dashboard (docs/ISLAND-DASHBOARD.md) in place of the tabbed view; it fades in and out
        // with the same timing as the view it replaces.
        DashboardView {
            id: dashboardView
            anchors.top: parent.top
            anchors.topMargin: Dash.px(12, Theme.u)
            anchors.horizontalCenter: parent.horizontalCenter
            width: window.openWidth - 2 * Theme.padding
            height: window.openHeight - Dash.px(12, Theme.u) - Theme.padding
            transformOrigin: Item.Top
            opacity: expandedView.opacity
            scale: expandedView.scale
            visible: window.dash && opacity > 0
            enabled: window.dash && window.expanded
            focus: window.dash && window.expanded
            Keys.onEscapePressed: window.open = false
            onCloseRequested: window.open = false
        }
    }

    // The shoulders: the screen edge curving into the island's sides while the dashboard is open.
    Repeater {
        model: [true, false]
        delegate: Shape {
            id: shoulder
            required property bool modelData
            readonly property real r: Dash.px(Dash.SHOULDER, Theme.u)
            width: r
            height: r
            x: modelData ? pill.x - r : pill.x + pill.width
            y: pill.y
            opacity: pill.flush
            visible: pill.flush > 0.01
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeWidth: -1
                fillColor: pill.color
                PathSvg { path: Dash.shoulderPath(shoulder.r, shoulder.modelData) }
            }
        }
    }

    // A click anywhere outside the island closes the open dashboard. The grab starts a moment after
    // the dashboard opens (like rosa's): started in the same instant, Hyprland clears it at once.
    property bool grabReady: false
    onOpenChanged: { grabReady = false; if (open && dash) grabDelay.restart(); }
    Timer { id: grabDelay; interval: 250; onTriggered: window.grabReady = window.open && window.dash }
    HyprlandFocusGrab {
        id: dashGrab
        windows: [window]
        active: window.dash && window.open && window.grabReady
        onCleared: { console.log("[island] dashboard closed by a click outside"); window.open = false; }
    }
}
