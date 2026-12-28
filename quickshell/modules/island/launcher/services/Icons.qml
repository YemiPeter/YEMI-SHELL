pragma Singleton
import QtQuick
import "../lib/match.js" as Match
import Quickshell

// pibble's own UI glyphs (weather/battery/checks/etc, as opposed to other
// apps' resolved icons) come from one vendored icon webfont, addressed by
// codepoint rather than name.
//
// Deliberately dependency-free: both Theme (which paints them) and Notifier
// (which classifies notifications by them) need this, and keeping it a leaf
// means neither has to import the other.
Singleton {
    id: root

    function url(name: string): string {
        if (!name)
            return "";
        if (name.startsWith("file://"))
            return name;
        if (name.startsWith("/"))
            return "file://" + name;
        return Quickshell.iconPath(name, true);
    }

    // App icons are all drawn at one size, so an icon drawn once (LauncherRoot prepares them) is there at once the next time.
    readonly property int drawn: 128
    // The size to ask for: a file keeps its own shape when only the width is given (a wide one would be squeezed into a square).
    function sourceSize(url: string): size { return Qt.size(drawn, background(url) ? 0 : drawn); }
    // An icon of the theme is drawn on the main thread, a file of its own in the background. KDE's icon library is not made for two
    // threads: drawing one in the background while the shell looks another one up crashed the whole shell (2026-12-28).
    function background(url: string): bool { return !url.startsWith("image://"); }

    // url -> iconShape(): does this icon need a tile behind it? Read off the picture the launcher has just drawn, on a small canvas.
    property var shapes: ({})
    property var asked: []
    function ask(url: string, w: real, h: real): void { if (url && !shapes[url] && !asked.some(a => a.url === url)) asked.push({ url: url, w: w, h: h }); }
    // Only for images that are Ready with this size and the usual fill mode: then the canvas takes the picture that is there. For
    // anything else it would start drawing it on another thread (see above).
    function measure(canvas): void {
        if (!canvas.available || !asked.length) return;
        const n = 56, next = Object.assign({}, shapes), ctx = canvas.getContext("2d");
        for (const a of asked) {
            const url = a.url, w = n * a.w / Math.max(a.w, a.h), h = n * a.h / Math.max(a.w, a.h);
            canvas.loadImage(url, sourceSize(url));
            if (!canvas.isImageLoaded(url)) continue;
            ctx.clearRect(0, 0, n, n);
            ctx.drawImage(url, (n - w) / 2, (n - h) / 2, w, h);
            const px = ctx.getImageData(0, 0, n, n).data, alpha = [];
            for (let i = 3; i < px.length; i += 4) alpha.push(px[i]);
            next[url] = Match.iconShape(alpha, n);
            canvas.unloadImage(url);
        }
        asked = [];
        shapes = next;
    }

    // codepoints looked up by hand from Material Symbols' own cmap - Private
    // Use Area codepoints carry no standard meaning outside this font.
}
