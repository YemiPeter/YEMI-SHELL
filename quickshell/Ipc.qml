import QtQuick
import Quickshell
import Quickshell.Io
import qs.compositor
import "services" as QsServices
import "singletons" as QsSingletons
import "modules/pill/Singletons"
import "modules/island/services" as Island
import "modules/island/launcher/services" as IslandLauncher
import "modules/island/lib/style.js" as Style
import "modules/island/lib/keys.js" as Keys

/**
 * Every `qs ipc call <target> <fn>` entry point. Compositor binds (Hyprland
 * modules/binds.lua, Niri config.d/70-binds.kdl) and scripts call these, so
 * target and function names are a public API: rename only with the binds.
 *
 * One more target lives with its module: `island` (open <tab>, close) in
 * modules/island/services/IslandState.qml, registered only while the island
 * bar style is loaded.
 */
Scope {
    id: ipc

    required property var shell
    required property var altSwitcher

    // Resolves an empty monitor argument to the focused monitor.
    function monitorOr(mon) {
        return mon || (Compositor.focusedMonitor?.name || "");
    }

    // Island bar style: the pill is off, so pill screens are answered by the
    // island (docs/ISLAND.md items 3 and 4).
    readonly property bool islandStyle: Style.normalizeBarStyle(QsSingletons.Flags.barStyle) === "island"

    readonly property bool macStyle: Style.normalizeBarStyle(QsSingletons.Flags.barStyle) === "mac"

    function toggleSurface(mon, surface) {
        if (macStyle && Keys.launcherPaneFor(surface, "mac") !== "") {
            IslandLauncher.LauncherState.toggle(Keys.launcherPaneFor(surface, "mac"), monitorOr(mon));
            return;
        }
        if (islandStyle) {
            var pane = Keys.launcherPaneFor(surface);
            if (pane !== "") {
                IslandLauncher.LauncherState.toggle(pane, monitorOr(mon));
                return;
            }
            var tab = Keys.islandTabFor(surface);
            if (tab !== "")
                Island.IslandState.toggleRequested(tab);
            return;
        }
        var target = monitorOr(mon);
        if (target.length > 0)
            QsSingletons.PillState.toggleSurface(target, surface);
    }

    IpcHandler {
        target: "wallpaper"

        function random(): void {
            // Still images only, matching the old random picker.
            var list = Walls.entries.filter(e => /\.(jpe?g|png|webp)$/i.test(e.path));
            if (list.length > 0)
                Walls.apply(list[Math.floor(Math.random() * list.length)].path);
        }

        function toggle(mon: string): void { ipc.toggleSurface(mon, "wallpaper"); }

        function reload(): void {
            try { QsSingletons.WallpaperState.reload() } catch (e) { console.log("[Ipc] wallpaper.reload ERROR:", e) }
        }
    }

    IpcHandler {
        target: "music"

        function toggle(): void { ipc.shell.toggleMusic(); }
    }

    // after-wall.sh is the single writer; this forces Dyn's FileView to
    // re-read colors.json and bump its revision.
    IpcHandler {
        target: "colors"

        function reload(): void {
            try { QsSingletons.Dyn.reload() } catch (e) { console.log("[Ipc] colors.reload ERROR:", e) }
        }
    }

    // All callers null-check the Loader item: the switcher may be inactive.
    IpcHandler {
        target: "altSwitcher"

        function toggle(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.toggle(); }
        // `open` on the item is shadowed by its `property bool open`.
        function open(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.openSwitcher(); }
        function close(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.close(); }
        function next(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.next(); }
        function previous(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.previous(); }
        // Alt-release hook (Hyprland bindr ALT ALT_L), gated on
        // altSwitcherAdvanceOnTap inside the switcher.
        function releaseCommit(): void { if (ipc.altSwitcher.item) ipc.altSwitcher.item.commitAndClose(); }
    }

    // toggle: legacy entry point (WelcomeDialog, older binds), opens the settings
    // pill surface on the focused monitor.
    // open [page]: the Settings window (YEMI SHELL's Settings app, its own
    // instance; scripts/open-settings.sh). Pages: appearance, notifications,
    // sound, focus, wifi, bluetooth, weather, about.
    IpcHandler {
        target: "settings"

        function toggle(): void { ipc.toggleSurface("", "settings"); }
        function open(page: string): void {
            Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh", page || ""]);
        }
    }

    // Usage: qs ipc call barStyle set <pill|island|mac>   (or: get)
    IpcHandler {
        target: "barStyle"

        function set(style: string): void {
            if (["pill", "island", "mac"].includes(style)) QsSingletons.Flags.barStyle = style;
        }
        function get(): string { return Style.normalizeBarStyle(QsSingletons.Flags.barStyle); }
    }

    // Usage: qs ipc call islandKind set <island|rosa>   (or: get; "notch" is taken as "island")
    // Which island the island style shows (Flags.islandKind).
    IpcHandler {
        target: "islandKind"

        function set(kind: string): void {
            // the Original Island is parked (modules/island/lib/style.js): only the Dynamic Mac Island runs
            if ((kind === "island" || kind === "notch") && Style.ORIGINAL_ISLAND_PARKED) console.warn("[Ipc] islandKind: the Original Island is parked");
            else if (kind === "island" || kind === "notch") QsSingletons.Flags.islandKind = "island";
            else if (kind === "rosa") QsSingletons.Flags.islandKind = "rosa";
        }
        function get(): string { return QsSingletons.Flags.islandKindUsed; }
    }

    // Usage: qs ipc call pill <surface> [monitor]
    IpcHandler {
        target: "pill"

        function launcher(mon: string): void { ipc.toggleSurface(mon, "launcher"); }
        function mixer(mon: string): void { ipc.toggleSurface(mon, "mixer"); }
        function calendar(mon: string): void { ipc.toggleSurface(mon, "calendar"); }
        function clipboard(mon: string): void { ipc.toggleSurface(mon, "clipboard"); }
        function power(mon: string): void { ipc.toggleSurface(mon, "power"); }
        function settings(mon: string): void { ipc.toggleSurface(mon, "settings"); }
        function keybinds(mon: string): void { ipc.toggleSurface(mon, "keybinds"); }
        function backups(mon: string): void { ipc.toggleSurface(mon, "backups"); }
        function updates(mon: string): void { ipc.toggleSurface(mon, "updates"); }
        function wallpaper(mon: string): void { ipc.toggleSurface(mon, "wallpaper"); }
        function link(mon: string): void { ipc.toggleSurface(mon, "link"); }
        function bluetooth(mon: string): void { ipc.toggleSurface(mon, "bluetooth"); }
        function battery(mon: string): void { ipc.toggleSurface(mon, "battery"); }
        function media(mon: string): void { ipc.toggleSurface(mon, "media"); }
        function sysmon(mon: string): void { ipc.toggleSurface(mon, "sysmon"); }
        function system(mon: string): void { ipc.toggleSurface(mon, "sysmon"); }
        function panels(mon: string): void { ipc.toggleSurface(mon, "panels"); }
        function alttab(mon: string): void { ipc.toggleSurface(mon, "alttab"); }
        function masteraudio(mon: string): void { ipc.toggleSurface(mon, "masteraudio"); }
        function recorder(mon: string): void { ipc.toggleSurface(mon, "recorder"); }
        function screenrec(mon: string): void { ipc.toggleSurface(mon, "recorder"); }
        function record(mon: string): void { ipc.toggleSurface(mon, "recorder"); }

        /**
         * Quick-record keybind (SUPER+D) cycles the whole flow with no surface:
         * recording → stop, counting down → cancel, chooser up → dismiss,
         * otherwise open the standalone source chooser on `mon`.
         */
        function quickRecord(mon: string): void {
            // Island style: no pill chooser; only stop or cancel a recording.
            if (ipc.islandStyle && !ScreenRec.recording && !ScreenRec.counting)
                return;
            if (ScreenRec.recording) {
                ScreenRec.stop();
            } else if (ScreenRec.counting) {
                ScreenRec.cancel();
            } else if (ScreenRec.quickChoosing) {
                ScreenRec.quickChoosing = false;
                ScreenRec.quickScreenChoosing = false;
            } else {
                ScreenRec.quickMon = ipc.monitorOr(mon);
                ScreenRec.quickScreenChoosing = false;
                ScreenRec.quickChoosing = true;
            }
        }

        function peek(mon: string): void { if (!ipc.islandStyle) QsSingletons.PillState.peek(mon); }
        function hide(): void {
            if (ipc.islandStyle) Island.IslandState.closeRequested();
            else QsSingletons.PillState.close();
        }
    }

    IpcHandler {
        target: "audio"

        function volumeUp(): void { QsServices.Audio.increaseVolume(); }
        function volumeDown(): void { QsServices.Audio.decreaseVolume(); }
        function mute(): void { QsServices.Audio.toggleMute(); }
        function micMute(): void { QsServices.Audio.toggleSourceMute(); }
    }

    IpcHandler {
        target: "brightness"

        function increment(): void { QsServices.Brightness.increaseBrightness(); }
        function decrement(): void { QsServices.Brightness.decreaseBrightness(); }
    }

    IpcHandler {
        target: "mpris"

        function playPause(): void { var p = QsServices.Players.active; if (p) p.playPause(); }
        function next(): void { var p = QsServices.Players.active; if (p) p.next(); }
        function previous(): void { var p = QsServices.Players.active; if (p) p.previous(); }
    }
}
