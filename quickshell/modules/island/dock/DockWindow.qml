import QtQuick
import Quickshell
import Quickshell.Wayland
import "../../../singletons" as QsSingletons
import "../../../compositor" as QsCompositor
import "lib/dock.js" as Dock

// One dock per monitor along the bottom edge (docs/ISLAND.md item 6). Two
// modes (Flags.islandDockMode): "autohide" (default) slides the dock up when
// the pointer touches the bottom edge and away after it leaves; "always"
// keeps it up and windows keep clear of it.
PanelWindow {
    id: root

    required property var modelData
    screen: modelData

    readonly property var compositor: QsCompositor.Compositor
    readonly property string mode: QsSingletons.Flags.islandDockMode === "always" ? "always" : "autohide"
    readonly property int gap: Math.round(8 * shelf.u)

    anchors { bottom: true; left: true; right: true }
    implicitHeight: shelf.shelfHeight + shelf.reach + gap
    exclusiveZone: Dock.dockReserve(mode, shelf.shelfHeight, gap)
    color: "transparent"
    WlrLayershell.layer: WlrLayer.Top
    // Own name: Hyprland blurs it and fades it instead of its bounce+slide
    // (hypr/modules/shell-layers.lua).
    WlrLayershell.namespace: "quickshell:dock"

    // ---------- apps ----------
    readonly property var windowsByApp: {
        void compositor.toplevels;
        void compositor.activeToplevel;
        const tls = compositor.toplevels || [];
        const out = { list: [], tls: {} };
        for (let i = 0; i < tls.length; i++) {
            const w = Dock.windowOf(tls[i], compositor.activeToplevel, compositor.isNiri);
            if (!w)
                continue;
            out.list.push(w);
            (out.tls[w.appId] = out.tls[w.appId] || []).push(tls[i]);
        }
        return out;
    }
    readonly property var items: {
        // The installed-apps list loads after start-up: look icons up again then.
        void DesktopEntries.applications.values.length;
        return Dock.dockItems(QsSingletons.Flags.islandDockPinned || [], windowsByApp.list)
            .map(it => Object.assign({ icon: root.iconFor(it.appId) }, it));
    }

    property var iconCache: ({})
    function entryFor(appId) {
        return DesktopEntries.heuristicLookup(appId);
    }
    // Icon theme first (entry icon, app id and short forms), then an absolute
    // Icon= path, then /usr/share/pixmaps (VS Code keeps its icon there).
    // Only found icons are cached: an early miss is tried again later.
    function iconFor(appId) {
        if (iconCache[appId])
            return iconCache[appId];
        const e = entryFor(appId);
        const entryIcon = e && e.icon ? e.icon : "";
        let icon = "";
        if (entryIcon.startsWith("/"))
            icon = "file://" + entryIcon;
        const names = Dock.iconNames(appId, entryIcon);
        for (let i = 0; !icon && i < names.length; i++)
            icon = Quickshell.iconPath(names[i], true) || "";
        if (!icon && names.length)
            icon = "file:///usr/share/pixmaps/" + names[0] + ".png";
        if (icon && e)
            iconCache[appId] = icon;
        return icon;
    }

    // Click: an open app is focused (again: its next window); a pinned app
    // that is not running is started.
    function activate(item) {
        const tls = windowsByApp.tls[item.appId] || [];
        if (tls.length === 0) {
            const e = entryFor(item.appId);
            if (e) {
                e.execute();
                QsSingletons.AppLaunches.tell(e);
            }
            return;
        }
        let idx = -1;
        for (let i = 0; i < tls.length; i++) {
            const w = Dock.windowOf(tls[i], compositor.activeToplevel, compositor.isNiri);
            if (w && w.focused) { idx = i; break; }
        }
        const target = idx >= 0 && tls.length > 1 ? tls[(idx + 1) % tls.length] : tls[Math.max(idx, 0)];
        if (compositor.isNiri) {
            if (target.id != null)
                compositor.dispatch("focus-window --id " + target.id);
        } else if (typeof target.activate === "function") {
            target.activate();
        } else {
            let addr = target.address || (target.wayland ? target.wayland.address : "");
            if (addr) {
                if (addr.indexOf("0x") !== 0)
                    addr = "0x" + addr;
                compositor.dispatch("focuswindow address:" + addr);
            }
        }
    }
    function togglePin(item) {
        QsSingletons.Flags.islandDockPinned = Dock.togglePinned(QsSingletons.Flags.islandDockPinned, item.appId);
    }

    // ---------- show / hide ----------
    property bool atEdge: false
    readonly property bool shown: Dock.dockShown(mode, atEdge, shelf.hovered || leaveDelay.running)
    onShownChanged: if (shown) atEdge = false
    Timer {
        id: leaveDelay
        interval: 400
    }
    Connections {
        target: shelf
        function onHoveredChanged() { if (!shelf.hovered) leaveDelay.restart(); }
    }

    // Input: the dock (and the room above it) while shown; only a 2 px strip
    // on the bottom edge while hidden, so it never blocks the desktop.
    mask: Region { item: root.shown ? hitArea : edgeStrip }

    Item {
        id: hitArea
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: shelf.baseWidth + 2 * shelf.iconSize
        height: parent.height
    }

    Item {
        id: edgeStrip
        anchors.bottom: parent.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        height: 2
        HoverHandler {
            onHoveredChanged: if (hovered) root.atEdge = true
        }
    }

    DockShelf {
        id: shelf
        width: parent.width
        height: parent.height
        bottomGap: root.gap
        y: root.shown ? 0 : parent.height
        opacity: root.shown ? 1 : 0
        Behavior on y { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: 180 } }
        items: root.items
        onActivated: item => root.activate(item)
        onPinToggled: item => root.togglePin(item)
    }
}
