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

    // codepoints looked up by hand from Material Symbols' own cmap - Private
    // Use Area codepoints carry no standard meaning outside this font.
}
