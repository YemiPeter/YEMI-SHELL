import QtQuick 6.10
import QtQuick.Effects
import Quickshell
import "../../../config" as QsConfig
import "../../../singletons" as QsSingletons
import "../../../compositor" as QsCompositor

// Bare running-apps strip for the bar's left cluster — NOT a pill. No
// background, no border: open apps just stick their icon next to the
// workspace pill, dock-style. Click focuses the app (cycles through its
// windows if it has several); the focused app gets a small accent dot
// underneath. Hides entirely when nothing is running.
Item {
    id: root

    property var screen

    readonly property real s: screen ? (screen.height / 1080) * QsSingletons.Flags.uiScale : 1
    readonly property var compositor: QsCompositor.Compositor
    readonly property var theme: QsSingletons.Theme

    readonly property int iconSize: 26 * root.s
    readonly property int cellSize: 28 * root.s

    implicitWidth: leftPad + iconRow.implicitWidth
    implicitHeight: cellSize

    // Breathing room between this strip and the workspace pill to its left.
    readonly property int leftPad: 12 * root.s
    visible: root.appItems.length > 0

    property var _entryCache: ({})

    // One entry per running appId: { appId, icon, toplevels, focused, ws, pos }.
    // Same derivation approach as the pill Workspaces: direct property reads
    // so the binding re-evaluates on every open/close/focus change.
    //
    // Row order mirrors the workspace dots to the left: an app whose (earliest)
    // window sits on an earlier workspace comes earlier in the strip. Within one
    // workspace apps keep the order they appear in the compositor's window list
    // (stable while they stay open, new windows append), so the row only moves
    // when a window changes workspace, or an app opens/closes.
    readonly property var appItems: {
        void compositor.toplevels;
        void compositor.activeToplevel;
        void compositor.workspaces;   // moving a window re-sorts the strip

        var tls = compositor.toplevels || [];
        var active = compositor.activeToplevel;
        var isNiri = compositor.isNiri;

        // Workspace position rank: the per-output idx when the backend exposes
        // one (niri), else the global id (Hyprland). Keyed by the workspace id
        // the toplevels carry, so the lookup below is shape-agnostic.
        var wsRank = {};
        var wss = compositor.workspaces || [];
        for (var k = 0; k < wss.length; k++) {
            var ws = wss[k];
            if (!ws || ws.id === undefined || ws.id === null) continue;
            wsRank[ws.id] = (ws.idx !== undefined && ws.idx !== null) ? ws.idx : ws.id;
        }

        var map = {};
        var order = [];
        for (var i = 0; i < tls.length; i++) {
            var tl = tls[i];
            if (!tl) continue;
            var appId = appIdFor(tl);
            if (!appId) continue;
            if (!map[appId]) {
                map[appId] = {
                    appId: appId,
                    icon: iconFor(appId),
                    toplevels: [],
                    focused: false,
                    // Sort keys: earliest workspace the app occupies, and the
                    // raw position of its first window (open-order tiebreak).
                    ws: 1e9,
                    pos: i
                };
                order.push(appId);
            }
            var entry = map[appId];
            entry.toplevels.push(tl);
            var rank = wsRank[wsIdFor(tl)];
            if (rank !== undefined && rank < entry.ws)
                entry.ws = rank;
            if (!entry.focused && isFocusedTl(tl, active, isNiri))
                entry.focused = true;
        }

        var out = [];
        for (var j = 0; j < order.length; j++)
            out.push(map[order[j]]);
        // Workspace order first; a shared workspace keeps opening order so two
        // apps on the same workspace never swap places on a focus change.
        out.sort(function (a, b) {
            if (a.ws !== b.ws) return a.ws - b.ws;
            if (a.pos !== b.pos) return a.pos - b.pos;
            return String(a.appId).localeCompare(String(b.appId));
        });
        if (QsSingletons.Flags.debug)
            console.log("[AppIcons] tls=" + tls.length + " apps=" + out.length
                        + " order=" + out.map(function (e) { return e.appId }).join(","));
        return out;
    }

    function appIdFor(tl): string {
        if (tl && typeof tl.appId === "string" && tl.appId) return tl.appId;
        if (tl && tl.wayland && typeof tl.wayland.appId === "string" && tl.wayland.appId) return tl.wayland.appId;
        if (tl && typeof tl.app_id === "string" && tl.app_id) return tl.app_id;
        if (tl && tl.clazz) return tl.clazz;
        if (tl && tl.lastIpcObject && tl.lastIpcObject.class) return tl.lastIpcObject.class;
        return "";
    }

    // Workspace id for a raw toplevel: niri exposes workspace_id (and at times
    // a `workspace` object), Hyprland a `workspace` object — and the raw ipc
    // object carries workspace.id on both the event and the list shape.
    function wsIdFor(tl): var {
        if (tl && tl.workspace_id !== undefined && tl.workspace_id !== null) return tl.workspace_id;
        if (tl && tl.workspace && tl.workspace.id !== undefined && tl.workspace.id !== null) return tl.workspace.id;
        if (tl && tl.lastIpcObject && tl.lastIpcObject.workspace && tl.lastIpcObject.workspace.id !== undefined)
            return tl.lastIpcObject.workspace.id;
        return undefined;
    }

    function isFocusedTl(tl, active, isNiri): bool {
        if (!tl || !active) return false;
        if (isNiri) {
            if (active.id != null && tl.id != null && String(active.id) === String(tl.id)) return true;
            return tl.is_focused === true || tl.is_active === true;
        }
        if (tl.activated === true) return true;
        if (active.address && tl.address && String(active.address) === String(tl.address)) return true;
        return false;
    }

    // iNiR brand icons (copied to assets/icons) — used as a fallback chain for
    // appIds that have no desktop-entry/system icon (terminals named after the
    // distro, AI chats, flatpak, etc.).
    readonly property string brandIconsRoot: Qt.resolvedUrl("../../../assets/icons/").toString()
    readonly property var brandIconMap: ({
        "arch": "arch-symbolic.svg", "archlinux": "arch-symbolic.svg",
        "cachyos": "cachyos-symbolic.svg", "cachy": "cachyos-symbolic.svg",
        "debian": "debian-symbolic.svg", "fedora": "fedora-symbolic.svg",
        "ubuntu": "ubuntu-symbolic.svg", "endeavouros": "endeavouros-symbolic.svg",
        "eos": "endeavouros-symbolic.svg", "gentoo": "gentoo-symbolic.svg",
        "nixos": "nixos-symbolic.svg", "nyarch": "nyarch-symbolic.svg",
        "linux": "linux-symbolic.svg", "org.gnome.nautilus": "desktop-symbolic.svg",
        "microsoft": "microsoft-symbolic.svg", "github": "github-symbolic.svg",
        "flatpak": "flatpak-symbolic.svg",
        "chatgpt": "openai-symbolic.svg", "openai": "openai-symbolic.svg",
        "gemini": "google-gemini-symbolic.svg", "deepseek": "deepseek-symbolic.svg",
        "ollama": "ollama-symbolic.svg", "openrouter": "openrouter-symbolic.svg",
        "mistral": "mistral-symbolic.svg", "claude": "ai-openai-symbolic.svg",
        "cloudflare": "cloudflare-dns-symbolic.svg", "warp": "crosshair-symbolic.svg"
    })

    function brandIconFor(appId): string {
        var lower = appId ? appId.toLowerCase() : "";
        // exact, then suffix/prefix containment ("org.arch.…" / "chatgpt-daemon")
        if (root.brandIconMap[lower] !== undefined)
            return root.brandIconsRoot + root.brandIconMap[lower];
        for (var k in root.brandIconMap) {
            if (lower.indexOf(k) !== -1)
                return root.brandIconsRoot + root.brandIconMap[k];
        }
        return "";
    }

    function iconFor(appId): string {
        if (appId in root._entryCache) return root._entryCache[appId];
        var hit = Quickshell.iconPath(appId, true);
        var apps = DesktopEntries.applications.values;
        var lower = appId.toLowerCase();
        for (var i = 0; i < apps.length; i++) {
            var e = apps[i];
            if (e && e.id && e.icon && e.id.toLowerCase() === lower) {
                hit = Quickshell.iconPath(e.icon, true);
                break;
            }
        }
        if (!hit || hit === "")
            hit = root.brandIconFor(appId);
        root._entryCache[appId] = hit;
        return hit;
    }

    // Click: focus this app's window. If the app is already focused and has
    // more windows, cycle to the next one.
    function focusApp(appItem): void {
        var tls = appItem ? appItem.toplevels : [];
        if (!tls || tls.length === 0) return;
        var isNiri = compositor.isNiri;
        var active = compositor.activeToplevel;
        var idx = -1;
        for (var i = 0; i < tls.length; i++) {
            if (isFocusedTl(tls[i], active, isNiri)) { idx = i; break; }
        }
        var target;
        if (idx >= 0 && tls.length > 1)
            target = tls[(idx + 1) % tls.length];
        else
            target = tls[Math.max(idx, 0)];
        activateTl(target);
    }

    function activateTl(tl): void {
        if (!tl) return;
        if (compositor.isNiri) {
            // niri requires the --id flag: `focus-window --id <ID>`
            if (tl.id != null) compositor.dispatch("focus-window --id " + tl.id);
        } else if (compositor.isHyprland) {
            if (typeof tl.activate === "function") {
                tl.activate();
            } else {
                var addr = tl.address || (tl.wayland ? tl.wayland.address : "");
                if (!addr) return;
                if (addr.indexOf("0x") !== 0) addr = "0x" + addr;
                compositor.dispatch("focuswindow address:" + addr);
            }
        }
    }

    // ── UI: bare icon row, no pill chrome ─────────────────────────────
    Row {
        id: iconRow
        anchors.verticalCenter: parent.verticalCenter
        anchors.left: parent.left
        anchors.leftMargin: root.leftPad
        spacing: 4 * root.s

        Repeater {
            model: root.appItems

            delegate: Item {
                id: cell
                required property var modelData
                readonly property var app: modelData

                width: root.cellSize
                height: root.cellSize

                // Hover highlight — a soft disc, since there is no pill chrome.
                Rectangle {
                    anchors.centerIn: parent
                    width: root.cellSize
                    height: root.cellSize
                    radius: width / 2
                    color: cellArea.containsMouse
                        ? Qt.rgba(root.theme.cream.r, root.theme.cream.g, root.theme.cream.b, 0.10)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                Image {
                    id: icon
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    sourceSize.width: Math.round(root.iconSize * 2)
                    sourceSize.height: Math.round(root.iconSize * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: cell.app ? (cell.app.icon || "") : ""
                    visible: status === Image.Ready && source !== ""
                    // Subtle shadow so each bare icon reads as floating over the
                    // wallpaper (the strip-level shadow can't show around a
                    // transparent glyph).
                    // Shadow suppressed under a compositor layer blur
                    // (Hyprland): the shadow spills past the icon onto
                    // transparent strip pixels and the layerrule blur reads
                    // as a frosted halo around each glyph. Tint keeps its
                    // layer either way.
                    layer.enabled: QsSingletons.Flags.barShadow || QsSingletons.Flags.barAppIconTint
                    layer.effect: MultiEffect {
                        shadowEnabled: QsSingletons.Flags.barShadow && root.compositor.qmlShadows
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowBlur: 0.5
                        shadowVerticalOffset: 1
                        colorization: QsSingletons.Flags.barAppIconTint ? 1.0 : 0.0
                        colorizationColor: root.theme.onGlow
                    }
                }

                // Fluent app-generic icon (from iNiR's pack) when nothing else
                // resolved — replaces the old blank neutral disc.
                Image {
                    anchors.centerIn: parent
                    width: root.iconSize
                    height: root.iconSize
                    sourceSize.width: Math.round(root.iconSize * 2)
                    sourceSize.height: Math.round(root.iconSize * 2)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    smooth: true
                    source: root.brandIconsRoot + "fluent/app-generic.svg"
                    visible: !icon.visible
                    layer.enabled: QsSingletons.Flags.barShadow || QsSingletons.Flags.barAppIconTint
                    layer.effect: MultiEffect {
                        shadowEnabled: QsSingletons.Flags.barShadow && root.compositor.qmlShadows
                        shadowColor: Qt.rgba(0, 0, 0, 0.5)
                        shadowBlur: 0.5
                        shadowVerticalOffset: 1
                        colorization: QsSingletons.Flags.barAppIconTint ? 1.0 : 0.0
                        colorizationColor: root.theme.onGlow
                    }
                }

                // Focused-app indicator: small accent dot under the icon.
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 1
                    width: cell.app && cell.app.focused ? 8 * root.s : 0
                    height: 2 * root.s
                    radius: 1
                    color: QsSingletons.Flags.barAppIconTint ? root.theme.cream : root.theme.onGlow
                    visible: width > 0
                    Behavior on width { NumberAnimation { duration: 140 } }
                }

                MouseArea {
                    id: cellArea
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.focusApp(cell.app)
                }
            }
        }
    }
}

