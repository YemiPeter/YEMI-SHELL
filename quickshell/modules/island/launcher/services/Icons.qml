pragma Singleton
import QtQuick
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
    readonly property int drawn: 112
    // An icon of the theme is drawn on the main thread, a file of its own in the background. KDE's icon library is not made for two
    // threads: drawing one in the background while the shell looks another one up crashed the whole shell (2026-12-28).
    function background(url: string): bool { return !url.startsWith("image://"); }

    // codepoints looked up by hand from Material Symbols' own cmap - Private
    // Use Area codepoints carry no standard meaning outside this font.
}
