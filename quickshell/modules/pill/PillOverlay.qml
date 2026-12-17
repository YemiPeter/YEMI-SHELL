import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../singletons" as QsSingletons
import "../../config" as QsConfig
import qs.compositor
import "../island/lib/style.js" as Style

// ═══════════════════════════════════════════════════════════════════════════════
// PillOverlay — two-window architecture
//
//   reserve  (WlrLayer.Top)    — claims exclusive zone at resting height so the
//                                Bar doesn't fight for that top-strip space.
//                                Zero interactive content; purely a spacer.
//
//   overlay  (WlrLayer.Overlay) — full-screen window that holds the Pill, all
//                                 fullscreen detection, and mask logic.  This
//                                 window's mask already correctly controls
//                                 click-through during fullscreen AND during
//                                 normal morph states.
// ═══════════════════════════════════════════════════════════════════════════════

Item {
    id: root
    required property var modelData
    property var barWindow: null

    // Island bar style: the pill windows keep running so settings, the
    // launcher and the other surfaces still open, but there is no resting
    // pill, no reserved strip and no toasts (the island owns banners).
    readonly property bool surfacesOnly: Style.normalizeBarStyle(QsSingletons.Flags.barStyle) === "island"

    // ── Reserve window (WlrLayer.Top, exclusive zone) ────────────────────────
    PanelWindow {
        id: reserve
        screen: root.modelData
        visible: !root.surfacesOnly

        // Claim the top strip so tiled windows sit below the pill's resting
        // position and the Bar doesn't compete for input routing there.
        anchors {
            top: true
            left: true
            right: true
        }
        implicitHeight: reserve.restH + reserve.topGap

        color: "transparent"
        WlrLayershell.layer: WlrLayer.Top
        exclusionMode: ExclusionMode.Ignore
        aboveWindows: true

        // No interactive content — this window is purely a spacer.
        // A zero-size Region keeps the layer surface valid without capturing
        // any input.
        mask: Region { width: 0; height: 0 }

        readonly property real s: root.modelData ? (root.modelData.height / 1080) * QsSingletons.Flags.uiScale : 1
        readonly property real restH: QsSingletons.Metrics.restHBase * s
        readonly property var config: QsConfig.Config
        readonly property real barHeight: config.bar.height
        readonly property real topGap: (barHeight - restH) / 2
    }

    // ── Overlay window (WlrLayer.Overlay, full content) ──────────────────────
    PanelWindow {
        id: overlay
        screen: root.modelData
        anchors {
            top: true
            left: true
            right: true
            bottom: true
        }
        margins.top: overlayTopOffset

        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: surfaceOpen ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand
        exclusionMode: ExclusionMode.Ignore

        // Mask: click-through when fullscreen, full capture when modal,
        // pill-only when resting.
        mask: monFullscreen ? hiddenRegion : (surfaceOpen ? fullRegion : (pillShown ? pillRegion : hiddenRegion))

        Region { id: hiddenRegion }

        Region {
            id: pillRegion
            readonly property real baseW: Math.max(pill.width, pill.targetW)
            x: pill.x + (pill.width - baseW) / 2
            y: pill.y - pill.inputPadTop
            width: baseW + pill.inputPadRight
            height: Math.max(pill.height, pill.targetH) + pill.inputPadTop
        }

        Region {
            id: fullRegion
            width: overlay.width
            height: overlay.height
        }

        // ── Helper properties ────────────────────────────────────────────────
        readonly property var config: QsConfig.Config
        readonly property real s: root.modelData ? (root.modelData.height / 1080) * QsSingletons.Flags.uiScale : 1
        readonly property real restH: QsSingletons.Metrics.restHBase * s
        readonly property real barHeight: config.bar.height
        // Overlay window has margins.top: 8*s (see overlayTopOffset below), which
        // shifts its ENTIRE coordinate system 8px lower than the Bar window (Bar has
        // no such margin). Without compensating here, the pill centers correctly
        // WITHIN the overlay, but sits 8px below the Bar's true centerline. This
        // subtracts that offset back out so absolute screen position lines up.
        readonly property real overlayTopOffset: 8 * s
        readonly property real topGap: (barHeight - restH) / 2 - overlayTopOffset
        readonly property string surface: QsSingletons.PillState.openMon === root.modelData.name ? QsSingletons.PillState.openSurface : ""
        readonly property bool surfaceOpen: surface.length > 0
        // Island style: the pill is drawn only for a surface or quick record.
        readonly property bool pillShown: Style.pillShown(root.surfacesOnly, surfaceOpen, pill.mode)

        // ── Fullscreen state ─────────────────────────────────────────────────
        property bool monFullscreen: false

        function updateFullscreen(): void {
            var desktop = Quickshell.env("XDG_CURRENT_DESKTOP");
            if (desktop && desktop.toLowerCase().indexOf("niri") >= 0) {
                // niriFsProc is Loader-gated (Niri-only); null when inactive.
                var proc = niriFsLoader.item
                if (proc && !proc.running) {
                    proc.output = "";
                    proc.running = true;
                }
                return;
            }

            // Hyprland: query hyprctl activeworkspace -j for live fullscreen state
            // hyprFsProc is Loader-gated (Hyprland-only); null when inactive.
            // NOTE: the loader instantiates asynchronously, so `.item` is null
            // for the first few frames after startup — the caller is a Timer
            // now, so a miss here simply retries on the next tick.

            var proc = hyprFsLoader.item

            if (proc && !proc.running) {
              proc.output = "";
              proc.running = true;
            }
        }

        // Niri fullscreen detection via niri msg -j windows IPC.
        // Loader-gated: the Process is never constructed off-Niri; callers
        // null-check niriFsLoader.item.
        Loader {
            id: niriFsLoader
            active: Compositor.isNiri
            sourceComponent: Process {
            id: niriFsProc
            property string output: ""
            command: ["niri", "msg", "-j", "windows"]
            running: false

            stdout: SplitParser {
                splitMarker: ""
                onRead: function(data) {
                    niriFsProc.output += data;
                }
            }

            onExited: code => {
                if (code === 0) {
                    try {
                        var windows = JSON.parse(niriFsProc.output.trim());
                        var isFullscreen = false;
                        for (var i = 0; i < windows.length; i++) {
                            if (windows[i].is_focused) {
                                var ts = windows[i].layout.tile_size;
                                if (ts && ts.length === 2) {
                                    var monW = root.modelData.width;
                                    var monH = root.modelData.height;
                                    if (ts[0] >= monW && ts[1] >= monH) {
                                        isFullscreen = true;
                                    }
                                }
                                break;
                            }
                        }
                        overlay.monFullscreen = isFullscreen;
                    } catch (e) {
                    }
                } else {
                }
            }
          }
        }

          // Hyprland fullscreen detection via hyprctl activeworkspace -j.


          // Loader-gated:the Process is never constructed off-Hyprland; callers
          // null-check hyprFsLoader.item.(Mirror of niriFsLoader.)
          Loader {
            id: hyprFsLoader
            active: Compositor.isHyprland
            sourceComponent: Process {
            id: hyprFsProc
            property string output: ""
            command: ["hyprctl", "activeworkspace", "-j"]
            running: false
          
            stdout: SplitParser {
              splitMarker: ""
              onRead: function(data) {
                hyprFsProc.output += data;
              }
            }
          
            onExited: code => {
              if (code === 0) {
                try {
                  var ws = JSON.parse(hyprFsProc.output.trim());
                  var isFullscreen = !!(ws && ws.hasfullscreen);
                  overlay.monFullscreen = isFullscreen;
                } catch (e) {
                  // Unparseable output (truncated read, hyprctl hiccup): fail
                  // OPEN. A stuck-true flag hides every pill surface with no
                  // event left to clear it, which is far worse than briefly
                  // showing the pill over a fullscreen window.
                  overlay.monFullscreen = false;
                }
              } else {
                // Same reasoning as the parse failure above: never leave the
                // pill stranded in the hidden state because a query failed.
                overlay.monFullscreen = false;
              }
            }
          }
        }
          
          // Poll fullscreen state. Niri has no event-driven IPC for this, and
          // Hyprland needs a safety net too: Component.onCompleted fires
          // before the gated Loader has produced its item, so the one-shot
          // check silently no-ops. Without a retry, `monFullscreen` keeps
          // whatever value it latched (a `fullscreen` raw event arriving
          // during shell startup was enough to strand it at true), and every
          // pill surface is then hidden by the fullscreen-slide transform
          // with no event left to clear it.
          // Hyprland polls slower than Niri: it gets event-driven updates via
          // the Compositor.rawEvent Connections below, so the timer only has
          // to cover the startup race and missed/coalesced events.
        Timer {
            interval: Compositor.runningCompositor === "niri" ? 500 : 2000
            running: Compositor.runningCompositor === "niri" || Compositor.runningCompositor === "hyprland"
            repeat: true
            triggeredOnStart: true
            onTriggered: overlay.updateFullscreen()
        }

        Component.onCompleted: {
            updateFullscreen();
        }

        // Re-check on compositor raw events (Hyprland events forwarded via Compositor)
        Connections {
            target: Compositor
            function onRawEvent(event) {
                var fsEvents = ["fullscreen", "fullscreen1", "fullscreen2", "openwindow", "closewindow", "movewindow", "workspace", "workspacev2"];
                if (fsEvents.indexOf(event.name) >= 0) {
                    Qt.callLater(overlay.updateFullscreen);
                }
            }
        }

        onMonFullscreenChanged: {
            if (monFullscreen) {
                QsSingletons.PillState.close();
            }
        }

        // Guard: if a surface is opened while fullscreen is already active
        // (e.g. via keybind IPC), immediately force-close it.
        // The `monFullscreen` transition case is already handled above;
        // this catches the "already fullscreen → keybind → toggleSurface" path.
        onSurfaceOpenChanged: {
            if (surfaceOpen && monFullscreen) {
                Qt.callLater(QsSingletons.PillState.close);
            }
        }

        // ── Pill instance ────────────────────────────────────────────────────
        // ⚠️ QML SCOPE RULE: bindings inside a named component instance
        // (Pill { id: pill }, MouseArea { }, etc.) do NOT auto-climb into
        // the parent window's scope. Must qualify with the parent window's id.
        //   ✔  anchors.topMargin: overlay.topGap
        //   ✗  anchors.topMargin: topGap  (silent ReferenceError)
        // Same applies to `enabled: overlay.surfaceOpen` on the backdrop
        // MouseArea below and `y: overlay.monFullscreen ? …` in the Translate.
        // ── Pill transform host ──────────────────────────────────────────────
        // The fullscreen-slide Translate (with its Behavior) lives on this
        // wrapper, OUTSIDE the pill's layer.enabled boundary. A Behavior-
        // animated transform on the layered item itself breaks stroked
        // ShapePath rendering inside the layer FBO on Niri (WifiGlyph arcs
        // vanish; see Compositor.qmlShadows — the layer is niri-only). The
        // wrapper is anchored at the overlay origin, so pill.x/y/width/height
        // and the pillRegion input mask keep their exact previous coords.
        // ⚠️ QML SCOPE RULE: bindings must qualify `overlay.` / `pill.` (see
        // the comment above — named-instance bindings do not auto-climb).
        Item {
            id: pillMover
            anchors.fill: parent
            // Surfaces-only: see overlay.pillShown.
            opacity: overlay.pillShown ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

            transform: Translate {
                y: overlay.monFullscreen ? -(pill.height + overlay.topGap) : 0
                Behavior on y {
                    NumberAnimation {
                        duration: 200
                        easing.type: Easing.OutCubic
                    }
                }
            }

            Pill {
                id: pill
                anchors.top: parent.top
                anchors.topMargin: overlay.topGap
                anchors.horizontalCenter: parent.horizontalCenter
                s: overlay.s
                screenName: root.modelData.name
                surface: overlay.surface
                toastsEnabled: !root.surfacesOnly
                forcePinned: QsSingletons.PillState.peekMon === root.modelData.name
                // Fullscreen opacity is state-driven (see states/transitions below):
                // hidden while fullscreen, visible otherwise. Each direction gets its
                // own hardcoded easing via a dedicated Transition, so an interrupted
                // or reversed animation can never reuse the previous direction's
                // easing (the old conditional Behavior snapshotted the stale curve).
                states: [
                    State {
                        name: "fullscreen"
                        when: overlay.monFullscreen
                        PropertyChanges {
                            target: pill
                            opacity: 0
                        }
                    },
                    State {
                        name: "normal"
                        when: !overlay.monFullscreen
                        PropertyChanges {
                            target: pill
                            opacity: 1
                        }
                    }
                ]
                transitions: [
                    // ENTER fullscreen: hide the pill. OutCubic fade stays synchronized
                    // with the OutCubic y-transform (both cover most distance early).
                    Transition {
                        from: "normal"
                        to: "fullscreen"
                        NumberAnimation {
                            target: pill
                            property: "opacity"
                            duration: 200
                            easing.type: Easing.OutCubic
                        }
                    },
                    // EXIT fullscreen: return the pill. InQuint keeps opacity near 0
                    // while the OutCubic y-transform is still mid-slide (OutCubic y
                    // covers most of its distance early), then rises late in the
                    // curve so the pill fades in as it settles.
                    Transition {
                        from: "fullscreen"
                        to: "normal"
                        NumberAnimation {
                            target: pill
                            property: "opacity"
                            duration: 200
                            easing.type: Easing.InQuint
                        }
                    }
                ]
                onRequestSurface: (name) => QsSingletons.PillState.toggleSurface(root.modelData.name, name)
                onRequestClose: QsSingletons.PillState.close()
            }
        }

        // ── Backdrop close area ──────────────────────────────────────────────
        MouseArea {
            anchors.fill: parent
            z: -1
            enabled: overlay.surfaceOpen
            onClicked: (mouse) => {
                if (!pill.contains(mouse)) {
                    QsSingletons.PillState.close()
                } else if (mouse.y <= pillRegion.y + 40 * pill.s) {
                    // Press on the header strip steps the open surface back
                    // one level (settings sub-surface → index, keybinds form →
                    // list); the settings index itself dismisses. The header
                    // controls are pure visuals, so presses over them fall
                    // through to here — this is the only back-arrow handler.
                    pill.surfaceBack()
                }
            }
        }
    }
}
