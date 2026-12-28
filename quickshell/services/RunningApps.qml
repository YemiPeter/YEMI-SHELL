pragma Singleton
// YEMI-Shell: the apps that are open now, one entry each with its name, icon and windows, and going to one of them. Read by the
// first bar's icon strip (modules/bar/components/AppIcons.qml, where this comes from) and by the left side of the Mac style's
// bar (qi/yemi/bar/BarApps.qml). The rules are in runningapps.js.
import QtQuick
import Quickshell
import "../compositor" as QsCompositor
import "../modules/altswitcher/altwindows.js" as AltWin
import "runningapps.js" as R

Singleton {
    id: root
    readonly property var compositor: QsCompositor.Compositor
    readonly property var apps: {
        void DesktopEntries.applications.values;      // the names and icons come a moment after the start
        return R.group(compositor.toplevels, compositor.activeToplevel, compositor.workspaces, compositor.isNiri).map(a => Object.assign(a, root.look(a.appId)));
    }

    property var _known: ({})
    Connections { target: DesktopEntries.applications; function onValuesChanged() { root._known = {} } }

    // the app's name and icon; drawn: the icon is one of our black line drawings, so it needs the colour of the text around it
    function look(appId) {
        if (_known[appId]) return _known[appId];
        // the shell's only window is its Settings
        if (appId === "org.yemishell.Settings" || appId === "org.quickshell") return _known[appId] = { name: "Settings", icon: Quickshell.iconPath("preferences-system", true), drawn: false };
        const id = appId.toLowerCase();
        const entry = DesktopEntries.applications.values.find(e => e && e.id && e.id.toLowerCase() === id) || DesktopEntries.heuristicLookup(appId);
        const own = (entry && entry.icon ? Quickshell.iconPath(entry.icon, true) : "") || Quickshell.iconPath(appId, true);
        return _known[appId] = { name: AltWin.appLabel(appId, entry ? entry.name : ""), icon: own || root.brandIcon(id), drawn: !own };
    }

    // go to the app; pressed again, to its next window
    function focus(appId) {
        const tl = R.target(root.apps.find(a => a.appId === appId), compositor.activeToplevel, compositor.isNiri);
        if (!tl) return;
        if (compositor.isNiri) { if (tl.id != null) compositor.dispatch("focus-window --id " + tl.id); return }
        if (typeof tl.activate === "function") { tl.activate(); return }
        const at = String(tl.address || (tl.wayland ? tl.wayland.address : "") || "");
        if (at) compositor.dispatch("focuswindow address:" + (at.startsWith("0x") ? at : "0x" + at));
    }

    // iNiR's brand icons (assets/icons), for windows without a desktop entry or an icon of their own
    readonly property var brands: ({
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
    function brandIcon(id) {
        const key = brands[id] !== undefined ? id : Object.keys(brands).find(k => id.indexOf(k) !== -1);
        return key ? Qt.resolvedUrl("../assets/icons/" + brands[key]).toString() : "";
    }
}
