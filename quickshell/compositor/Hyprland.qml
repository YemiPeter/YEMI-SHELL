import Quickshell
import Quickshell.Hyprland
import QtQuick 6.10

Item {
    id: root
    
    property bool enabled: false
    
    // Forward raw Hyprland events so Compositor can re-emit them
    // without consumers needing to import Quickshell.Hyprland.
    signal rawEvent(var event)
    
    // Only activate when enabled
    readonly property var toplevels: enabled ? Hyprland.toplevels : []
    readonly property var workspaces: enabled ? Hyprland.workspaces : []
    readonly property var monitors: enabled ? Hyprland.monitors : []
    
    readonly property var activeToplevel: enabled ? Hyprland.activeToplevel : null
    readonly property var focusedWorkspace: enabled ? Hyprland.focusedWorkspace : null
    readonly property var focusedMonitor: enabled ? Hyprland.focusedMonitor : null
    readonly property int activeWsId: enabled ? (focusedWorkspace?.id ?? 1) : 1
    
    function dispatch(request: string): void {
        if (!enabled) return;

        if (Hyprland.usingLua) {
            request = translateDispatch(request);
        }

        Hyprland.dispatch(request);
    }

    /**
     * Legacy `hyprctl dispatch` strings -> Lua dispatchers (Hyprland >= 0.55
     * with Lua config). Each rule maps a verb to a function of its argument.
     * Strings already in Lua form (`hl.`) and unknown verbs pass through
     * unchanged, so callers can also hand over raw Lua.
     */
    readonly property var dispatchRules: ({
        "workspace":       a => 'hl.dsp.focus({workspace = "' + a + '"})',
        "focuswindow":     a => 'hl.dsp.focus({window = "' + a + '"})',
        "movetoworkspace": a => {
            const p = a.split(",");
            return 'hl.dsp.window.move({workspace = "' + p[0].trim() + '", window = "' + (p[1] || "").trim() + '"})';
        },
        "movefocus":       a => 'hl.dsp.focus({direction = "' + ({l: "left", r: "right", u: "up", d: "down"}[a] || a) + '"})',
        "killactive":      () => "hl.dsp.window.close()",
        "togglefloating":  () => 'hl.dsp.window.float({action = "toggle"})',
        "fullscreen":      () => "hl.dsp.window.fullscreen()",
        "exec":            a => 'hl.dsp.exec_cmd("' + a.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '")',
        "quit":            () => "hl.dsp.exit()",
        "exit":            () => "hl.dsp.exit()"
    })

    function translateDispatch(request: string): string {
        request = request.trim();
        if (request.startsWith("hl."))
            return request;

        const sp = request.indexOf(" ");
        const verb = sp < 0 ? request : request.slice(0, sp);
        const arg = sp < 0 ? "" : request.slice(sp + 1).trim();
        const rule = dispatchRules[verb];
        if (rule)
            return rule(arg);

        console.warn("[Hyprland] no Lua translation for dispatch:", request);
        return request;
    }
    
    function monitorFor(screen: var): var {
        if (enabled) {
            return Hyprland.monitorFor(screen);
        }
        return null;
    }
    
    // Get occupied workspaces (workspaces with windows)
    function getOccupiedWorkspaces(): var {
        if (!enabled) return {};
        
        const occupied = {};
        for (const ws of workspaces.values) {
            occupied[ws.id] = (ws.lastIpcObject?.windows ?? 0) > 0;
        }
        return occupied;
    }
    
    // Refresh timer to ensure updates when events are missed
    Timer {
        interval: 500
        running: enabled
        repeat: true
        onTriggered: {
            if (enabled) {
                Hyprland.refreshWorkspaces();
            }
        }
    }
    
    Connections {
        target: enabled ? Hyprland : null
        
        function onRawEvent(event: var): void {
            if (!enabled) return;
            
            // Forward to Compositor layer
            root.rawEvent(event);
            
            const n = event.name;
            if (n.endsWith("v2"))
                return;
                
            // More aggressive refresh for workspace changes
            if (["workspace", "moveworkspace", "activespecial", "focusedmon", "activewindow"].includes(n)) {
                Hyprland.refreshWorkspaces();
                Hyprland.refreshMonitors();
            } else if (["openwindow", "closewindow", "movewindow"].includes(n)) {
                Hyprland.refreshToplevels();
                Hyprland.refreshWorkspaces();
            } else if (n.includes("workspace")) {
                Hyprland.refreshWorkspaces();
            } else if (n.includes("window")) {
                Hyprland.refreshToplevels();
                Hyprland.refreshWorkspaces();
            }
        }
    }
}