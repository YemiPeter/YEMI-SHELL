import Quickshell
import Quickshell.Io
import QtQuick 6.10

Item {
    id: root
    
    property bool enabled: false
    
    // Properties that will be updated via Niri IPC
    readonly property var toplevels: enabled ? _niriState.toplevels : []
    readonly property var workspaces: enabled ? _niriState.workspaces : []
    readonly property var monitors: enabled ? _niriState.monitors : []
    
    readonly property var activeToplevel: enabled ? _niriState.activeToplevel : null
    readonly property var focusedWorkspace: enabled ? _niriState.focusedWorkspace : null
    readonly property var focusedMonitor: enabled ? _niriState.focusedMonitor : null
    readonly property int activeWsId: enabled ? (_niriState.focusedWorkspace?.id ?? 1) : 1
    
    // Internal state object to hold Niri data
    QtObject {
        id: _niriState
        
        property var toplevels: ({})
        property var workspaces: ({})
        property var monitors: ({})
        property var activeToplevel: null
        property var focusedWorkspace: null
        property var focusedMonitor: null
    }
    
    // Temporary processes for workspace and window updates
    Process {
        id: workspaceProc
        property string output: ""
        command: ["niri", "msg", "--json", "workspaces"]
        running: false

        stdout: SplitParser {
            splitMarker: ""
            onRead: function(data) {
                workspaceProc.output += data;
            }
        }

        onExited: code => {
            if (code === 0)
                root.parseWorkspaces(output);
            else
                console.warn("Failed to query niri workspaces");
        }
    }
    
    Process {
        id: windowProc
        property string output: ""
        command: ["niri", "msg", "--json", "windows"]
        running: false

        stdout: SplitParser {
            splitMarker: ""
            onRead: function(data) {
                windowProc.output += data;
            }
        }

        onExited: code => {
            if (code === 0)
                root.parseWindows(output);
            else
                console.warn("Failed to query niri windows");
        }
    }

    Process {
        id: monitorProc
        property string output: ""
        command: ["niri", "msg", "--json", "outputs"]
        running: false

        stdout: SplitParser {
            splitMarker: ""
            onRead: function(data) {
                monitorProc.output += data;
            }
        }

        onExited: code => {
            if (code === 0)
                root.parseMonitors(output);
            else
                console.warn("Failed to query niri monitors");
        }
    }

    Process {
        id: dispatchProc
        running: false
    }
    
    function dispatch(request: string): void {
        if (!enabled || dispatchProc.running)
            return;

        var parts = request.trim().split(/\s+/);
        if (parts[0] === "workspace" && parts.length > 1) {
            // niri's `focus-workspace <REFERENCE>` is scoped to the *focused*
            // monitor, so focusing an index while keyboard focus is elsewhere hits
            // the wrong monitor. Resolve the index to its output and focus that
            // monitor first. Harmless on single-monitor (focuses the only output).
            // Note: niri 26.04 has no `focus-workspace --id`; it only takes an
            // index/name, so we dispatch by idx (position), which is what the
            // pill's dots are ordered by.
            var idx = parts[1];
            var output = null;
            var wss = _niriState.workspaces;
            for (var id in wss) {
                if (String(wss[id].idx) === idx) {
                    output = wss[id].output;
                    break;
                }
            }
            if (output) {
                dispatchProc.command = ["sh", "-c",
                    "niri msg action focus-monitor '" + output + "' && niri msg action focus-workspace " + idx];
            } else {
                dispatchProc.command = ["niri", "msg", "action", "focus-workspace", idx];
            }
        } else {
            dispatchProc.command = ["niri", "msg", "action"].concat(parts);
        }
        dispatchProc.running = true;
    }
    
    function monitorFor(screen: var): var {
        if (enabled) {
            // Match by screen name
            for (var monitorId in _niriState.monitors) {
                var monitor = _niriState.monitors[monitorId];
                if (monitor.output === screen.name) {
                    return monitor;
                }
            }
        }
        return null;
    }
    
    function getOccupiedWorkspaces(): var {
        if (!enabled) return {};
        
        const occupied = {};
        for (var wsId in _niriState.workspaces) {
            var ws = _niriState.workspaces[wsId];
            occupied[wsId] = (ws.windows ?? 0) > 0;
        }
        return occupied;
    }
    
    // Event-driven refresh: `niri msg event-stream` prints one JSON event per
    // line on every state change. We only use it as a "something changed"
    // signal (debounced), then re-run the three snapshot queries. A slow
    // timer remains as a safety net if the stream dies or an event is missed.
    Process {
        id: eventStream
        command: ["niri", "msg", "--json", "event-stream"]
        running: root.enabled

        stdout: SplitParser {
            onRead: function(line) { debounce.restart(); }
        }

        // Compositor restart or crash: retry shortly instead of going stale.
        onExited: if (root.enabled) streamRestart.start()
    }

    Timer { id: streamRestart; interval: 2000; onTriggered: if (root.enabled) eventStream.running = true }
    Timer { id: debounce; interval: 40; onTriggered: root.updateNiriState() }

    Timer {
        interval: 5000
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.updateNiriState()
    }

    function updateNiriState(): void {
        if (!enabled) return;
        
        // Update workspaces
        updateWorkspaces();
        
        // Update windows (toplevels)
        updateWindows();
        
        // Update monitors
        updateMonitors();
    }
    
    function updateWorkspaces(): void {
        if (!enabled || workspaceProc.running) return;

        workspaceProc.output = "";
        workspaceProc.running = true;
    }
    
    function updateWindows(): void {
        if (!enabled || windowProc.running) return;

        windowProc.output = "";
        windowProc.running = true;
    }

    function updateMonitors(): void {
        if (!enabled || monitorProc.running) return;

        monitorProc.output = "";
        monitorProc.running = true;
    }

    function parseWorkspaces(output: string): void {
        try {
            var workspaceData = JSON.parse(output.trim());

            // Convert array to object keyed by workspace ID for easier lookup.
            // Normalize each row so consumers never depend on Niri's raw shape:
            //  - name is null by default (user-set), so fall back to a label so
            //    the OSD flash / dot label never see null.
            //  - keep both id (stable, global) and idx (position on its monitor)
            //    since niri only lets you focus a workspace by index/name, not id.
            //  - isActive mirrors Niri's is_active (visible on its output) which is
            //    the per-monitor truth the pill dot must track; is_focused is global.
            var newWorkspaces = {};
            var newFocusedWorkspace = null;

            for (var i = 0; i < workspaceData.length; i++) {
                var src = workspaceData[i];
                var ws = {
                    id: src.id,
                    idx: src.idx,
                    name: src.name != null ? src.name : ("WS " + src.idx),
                    output: src.output,
                    isActive: src.is_active === true,
                    is_focused: src.is_focused === true
                };
                newWorkspaces[ws.id] = ws;

                // Identify the globally focused workspace (used by fast path / fallback)
                if (ws.is_focused) {
                    newFocusedWorkspace = ws;
                }
            }

            _niriState.workspaces = newWorkspaces;
            _niriState.focusedWorkspace = newFocusedWorkspace;

            // Re-link activeWorkspace onto the monitor rows and reassign the
            // monitors map, so consumers that read monitors (parallax, OSD,
            // bar/pill workspaces) refresh in the same poll cycle as the
            // switch instead of waiting for the next monitors parse.
            root.linkWorkspacesToMonitors();
        } catch (e) {
            console.warn("Failed to parse workspace data:", e);
        }
    }

    function parseWindows(output: string): void {
        try {
            var windowData = JSON.parse(output.trim());

            // Convert array to object keyed by window ID for easier lookup
            var newToplevels = {};
            var newActiveToplevel = null;

            for (var i = 0; i < windowData.length; i++) {
                var win = windowData[i];
                newToplevels[win.id] = win;

                // Identify the active/focused window
                if (win.is_focused) {
                    newActiveToplevel = win;
                }
            }

            _niriState.toplevels = newToplevels;
            _niriState.activeToplevel = newActiveToplevel;
        } catch (e) {
            console.warn("Failed to parse window data:", e);
        }
    }

    function parseMonitors(output: string): void {
        try {
            var monitorData = JSON.parse(output.trim());

            // niri msg --json outputs returns an object keyed by output name
            // e.g. {"eDP-1": { name: "eDP-1", make: "...", ... }}
            // Transform into a shape compatible with Hyprland.monitors entries:
            // { output, name, width, height, refresh, scale, x, y, availableModes, activeWorkspace }
            var newMonitors = {};
            var newFocusedMonitor = null;

            for (var outputName in monitorData) {
                var src = monitorData[outputName];
                var logical = src.logical || {};

                // Build the available modes list in Hyprland format
                var modes = (src.modes || []).map(function(m, idx) {
                    return {
                        w: m.width,
                        h: m.height,
                        hz: m.refresh_rate / 1000,
                        raw: m.width + "x" + m.height + "@" + (m.refresh_rate / 1000).toFixed(2) + "Hz"
                    };
                });

                var monitor = {
                    output: src.name,
                    name: src.name,
                    width: logical.width || 0,
                    height: logical.height || 0,
                    refresh: (src.modes && src.modes.length > 0) ? src.modes[src.current_mode || 0].refresh_rate / 1000 : 60,
                    scale: logical.scale || 1,
                    x: logical.x || 0,
                    y: logical.y || 0,
                    availableModes: modes,
                    modes: modes,
                    // activeWorkspace is not provided by niri outputs directly;
                    // we'll populate it from workspace data when we parse workspaces
                    activeWorkspace: null
                };

                newMonitors[outputName] = monitor;

                // Determine focused monitor (first one with x=0,y=0 is primary)
                if (!newFocusedMonitor || (monitor.x === 0 && monitor.y === 0)) {
                    newFocusedMonitor = monitor;
                }
            }

            // Link active workspaces into the fresh rows BEFORE the single
            // map assignment. Assigning the unlinked map first transiently
            // exposes activeWorkspace = null to every downstream binding:
            // the OSD's activeWsName flips 'WS n' -> '' -> 'WS n' each poll,
            // re-triggering the workspace flash every cycle and pinning the
            // pill in its workspace OSD on niri.
            _niriState.monitors = root.linkWorkspaces(newMonitors);
            _niriState.focusedMonitor = newFocusedMonitor;
        } catch (e) {
            console.warn("Failed to parse monitor data:", e);
        }
    }

    /**
     * Pure linker: given a monitors map (either a fresh parse whose rows have
     * no activeWorkspace yet, or the current map being refreshed against new
     * workspace data), return a NEW map with each output's active workspace
     * linked in — without touching any state. Callers assign the result once,
     * so consumers never observe a transient unlinked map.
     *
     * Niri's is_active means "this workspace is currently shown on its output"
     * — exactly one per monitor — so every monitor gets its own activeWorkspace.
     * is_focused is global (one across all outputs), kept only as a fallback.
     */
    function linkWorkspaces(mons: var): var {
        var ws = _niriState.workspaces;
        var linked = {};
        for (var output in mons) {
            // Shallow-copy each monitor row so the returned map is a distinct
            // object; the copy starts with no active workspace.
            var mon = mons[output];
            var copy = {};
            for (var k in mon)
                copy[k] = mon[k];
            copy.activeWorkspace = null;
            linked[output] = copy;
        }
        for (var wsId in ws) {
            var w = ws[wsId];
            if (w.output && linked[w.output] && (w.isActive || w.is_focused)) {
                linked[w.output].activeWorkspace = w;
            }
        }
        return linked;
    }

    /**
     * Re-link the current monitors map against the current workspaces state
     * and reassign it, so consumers that read monitors (parallax, OSD,
     * bar/pill workspaces) refresh in the same poll cycle as the switch
     * instead of waiting for the next monitors parse.
     */
    function linkWorkspacesToMonitors(): void {
        _niriState.monitors = root.linkWorkspaces(_niriState.monitors);
    }
    
}