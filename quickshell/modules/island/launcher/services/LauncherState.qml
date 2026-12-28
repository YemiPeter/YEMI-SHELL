pragma Singleton

import QtQuick
import Quickshell
import "../lib/match.js" as Match

// State for the island launcher window: which page is shown (apps or
// walls), the search, the selection and the wallpaper carousel. Cut down
// from pibble launcher/LauncherState.qml (GPL-3.0) to what the copied pages
// read; no clock, clipboard, settings, power/reboot or gestures.
Singleton {
    id: root

    property bool shown: false
    // "apps" (Super+Space) or "walls" (Super+W).
    property string pane: "apps"
    property string query: ""
    // The monitor it opens on ("" = every monitor's window may show it).
    property string screenName: ""

    signal launchRequested(var entry)
    // Before every open: the pages put their entrance back to the start, so
    // the pane change below replays it (pibble resets before the change).
    signal aboutToOpen()
    signal wallpaperRequested(var wall)

    function open(p, mon) {
        root.screenName = mon || "";
        root.aboutToOpen();
        // Always a real pane change, even when reopening the same page: the
        // pages start their entrance animation on it.
        root.pane = "";
        root.pane = p === "walls" ? "walls" : "apps";
        root.query = "";
        root.selected = 0;
        root.pointed = false;
        if (root.pane === "walls")
            Wallpapers.rescan();
        // The picker opens on the wallpaper in use, not on the first one.
        root.wallpaperSelected = Match.indexOfPath(root.wallpaperMatches, Wallpapers.current);
        root.carouselStep = root.wallpaperSelected;
        root.shown = true;
    }
    function close() { root.shown = false; }
    // A launcher key: opens its page; the same page open closes; the other
    // page open switches to this one.
    function toggle(p, mon) {
        if (root.shown && root.pane === p)
            root.close();
        else
            root.open(p, mon);
    }

    // ---------- apps ----------
    readonly property bool drawerOpen: root.pane === "apps"
    readonly property var matches: Match.sortApps(Apps.all, Apps.counts, root.query)
    property int selected: 0
    onMatchesChanged: selected = 0
    // The keys are on an app: marked, and Enter opens it. Nothing is marked when the launcher opens or a page is turned by hand.
    property bool pointed: false
    onQueryChanged: pointed = query.trim() !== ""
    readonly property int appPages: Math.max(1, Math.ceil(matches.length / appPageSize))
    function turnPage(dir) {
        const to = Match.turn(appPage, appPages, dir);
        if (to === appPage) return;
        pointed = false;
        selected = to * appPageSize;
    }
    readonly property int appPageSize: Settings.appsCols * Settings.appsRows
    readonly property int appPage: appPageSize > 0 ? Math.floor(selected / appPageSize) : 0
    readonly property bool warmingApps: false

    // ---------- wallpapers ----------
    function wallpaperName(wall) { return Match.wallName(wall); }
    readonly property var wallpaperMatches: Match.filterWalls(Wallpapers.list, root.query, Settings.wallpaperStyle)
    property int wallpaperSelected: 0
    onWallpaperMatchesChanged: { wallpaperSelected = 0; carouselStep = 0; }
    readonly property int wallpaperPageSize: Settings.wallsCols * Settings.wallsRows
    readonly property int wallpaperPage: wallpaperPageSize > 0 ? Math.floor(wallpaperSelected / wallpaperPageSize) : 0
    readonly property int wallpaperWarmTick: 0
    readonly property bool warmingWallpapers: false

    // carousel style: unbounded step drives the slide, wallpaperSelected
    // stays the bounded index (see pibble moveCarousel)
    readonly property int carouselSlotSpacing: 262
    property int carouselStep: 0
    property real carouselAnim: carouselStep
    property bool carouselDragging: false
    property bool carouselEmpty: false
    Behavior on carouselAnim {
        enabled: !root.carouselDragging
        NumberAnimation { duration: 300; easing.type: Easing.OutCubic }
    }
    function moveCarousel(dir) {
        const count = wallpaperMatches.length;
        if (!count)
            return;
        carouselStep += dir;
        wallpaperSelected = Match.wrapStep(wallpaperSelected, count, dir);
    }
    // One click on a wallpaper (owner, 2026-12-17): slide it to the centre
    // (`steps` = how far it sits from the centre) and apply it at once. The
    // picker stays open so the move is seen and more can be tried; Enter and
    // Escape still close it.
    function pickWall(wall, steps) {
        if (!wall)
            return;
        if (steps)
            moveCarousel(steps);
        Wallpapers.apply(wall.path);
    }

    // The wallpaper the strip has come to rest on: follows the selection only
    // after it has stayed put for a moment, so scrolling past video
    // wallpapers does not open a video player for each one (that open blocks
    // drawing and made the strip stutter).
    property var settledWall: null
    onWallpaperSelectedChanged: { settledWall = null; settleTimer.restart(); }
    property Timer settleTimer: Timer {
        interval: 250
        onTriggered: root.settledWall = root.wallpaperMatches[root.wallpaperSelected] ?? null
    }

    function jumpCarousel() {
        const q = root.query.toLowerCase().trim();
        if (!q) { carouselEmpty = false; return; }
        let best = -1, bestScore = -Infinity;
        for (let i = 0; i < Wallpapers.list.length; i++) {
            const s = Match.fuzzyScore(Match.wallName(Wallpapers.list[i]).toLowerCase(), q);
            if (s !== null && s > bestScore) { bestScore = s; best = i; }
        }
        if (best < 0) { carouselEmpty = true; return; }
        carouselEmpty = false;
        const count = Wallpapers.list.length;
        if (count > 0 && best !== wallpaperSelected) {
            let delta = ((best - wallpaperSelected) % count + count) % count;
            if (delta > count / 2)
                delta -= count;
            carouselStep += delta;
            wallpaperSelected = best;
        }
    }
    function carouselDragTo(dx) {
        carouselDragging = true;
        carouselAnim = carouselStep - dx / root.carouselSlotSpacing;
    }
    function carouselDragEnd(dx, vx) {
        const carried = Math.abs(dx) + Math.abs(vx) * 0.28;
        if (carried >= 24)
            moveCarousel((dx < 0 ? 1 : -1) * Math.max(1, Math.round(carried / root.carouselSlotSpacing)));
        carouselDragging = false;
        carouselAnim = Qt.binding(() => root.carouselStep);
    }

    // ---------- no power/reboot pull, no gestures in the island launcher ----------
    readonly property real powerPull: 0
    readonly property real rebootPull: 0
    readonly property bool promptOpen: false
    function gestureRelease(dx, dy) {}

    // ---------- keyboard ----------
    function navigate(dx, dy) {
        if (pane === "apps") {
            if (!pointed) { pointed = matches.length > 0; return; }     // the first press only shows where the keys are
            selected = dy !== 0
                ? Match.rowMove(selected, matches.length, Settings.appsCols, Settings.appsRows, dy)
                : Match.hMove(selected, matches.length, dx);
        } else if (Settings.wallpaperStyle !== "grid") {
            moveCarousel(dy !== 0 ? dy : dx);
        } else {
            wallpaperSelected = dy !== 0
                ? Match.vMove(wallpaperSelected, wallpaperMatches.length, Settings.wallsCols, Settings.wallsRows, dy)
                : Match.hMove(wallpaperSelected, wallpaperMatches.length, dx);
        }
    }
    // Enter: launch the selected app, or apply the selected wallpaper.
    function activate() {
        if (pane === "walls") {
            const w = wallpaperMatches[wallpaperSelected];
            if (w)
                root.wallpaperRequested(w);
        } else if (matches.length && pointed) {
            root.launchRequested(matches[selected]);
        }
    }

    // A wallpaper pick (Enter or a click on a tile) goes through the shell's
    // one setter, then the picker closes.
    onWallpaperRequested: wall => {
        if (!wall)
            return;
        Wallpapers.apply(wall.path);
        root.close();
    }
}
