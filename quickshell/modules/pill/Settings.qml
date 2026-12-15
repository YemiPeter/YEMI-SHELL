pragma ComponentBehavior: Bound

import QtQuick
import qs.compositor
import "Singletons"

/**
 * SETTINGS index: a short list of categories grouped into Shell and Control.
 * Each row carries its glyph, name and caption, and morphs the pill into that
 * category's sub-surface. Arrow keys move the focused row with the glowing seam
 * and Return opens it. The Shell group holds Appearance, Panels, Display,
 * Input and Background; the Control group holds Keybinds, Idle / Lock and
 * Updates.
 */
SettingsSurface {
    id: root

    implicitHeight: content.implicitHeight

    rows: (function () {
        var list = [
            { item: appearanceRow, kind: "nav", surface: "appearance" },
            { item: panelsRow, kind: "nav", surface: "panels" },
            { item: lookRow, kind: "nav", surface: "look" },
            { item: displayRow, kind: "nav", surface: "display" },
            { item: inputRow, kind: "nav", surface: "input" },
            { item: backgroundRow, kind: "nav", surface: "background" },
            { item: keybindsRow, kind: "nav", surface: "keybinds" },
            { item: idleRow, kind: "nav", surface: "idlelock" },
            { item: backupsRow, kind: "nav", surface: "backups" },
            { item: updatesRow, kind: "nav", surface: "updates" }
        ];
        if (!Compositor.isHyprland)
            list = list.filter(function (r) { return r.surface !== "look"; });
        return list;
    })()

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            title: "SETTINGS"
        }

        Text {
            topPadding: 16 * root.s
            bottomPadding: 2 * root.s
            leftPadding: 12 * root.s
            text: "Shell"
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 8.5 * root.s
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.2 * root.s
        }

        SettingsRow {
            id: appearanceRow
            surface: root
            captionOnFocus: true
            icon: "sparkles"
            name: "Appearance"
            sub: "Clock, glyphs, accent palette"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === appearanceRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: panelsRow
            surface: root
            captionOnFocus: true
            icon: "app-window"
            name: "Panels"
            sub: "Alt+Tab, master audio, overlay panels"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === panelsRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: lookRow
            surface: root
            visible: Compositor.isHyprland
            captionOnFocus: true
            icon: "app-window"
            name: "Look"
            sub: "Gaps, rounding, blur, opacity"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === lookRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: displayRow
            surface: root
            captionOnFocus: true
            icon: "monitor"
            name: "Display"
            sub: "Resolution, refresh, scale"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === displayRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: inputRow
            surface: root
            captionOnFocus: true
            icon: "mouse"
            name: "Input"
            sub: "Pointer, keyboard, cursor"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === inputRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: backgroundRow
            surface: root
            visible: Compositor.isNiri
            captionOnFocus: true
            icon: "app-window"
            name: "Background"
            sub: "Wallpaper dim & vignette"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === backgroundRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        Text {
            topPadding: 16 * root.s
            bottomPadding: 2 * root.s
            leftPadding: 12 * root.s
            text: "Control"
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 8.5 * root.s
            font.weight: Font.Bold
            font.capitalization: Font.AllUppercase
            font.letterSpacing: 1.2 * root.s
        }

        SettingsRow {
            id: keybindsRow
            surface: root
            captionOnFocus: true
            icon: "keyboard"
            name: "Keybinds"
            sub: "Rebind, add, set commands"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === keybindsRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: idleRow
            surface: root
            captionOnFocus: true
            icon: "lock"
            name: "Idle / Lock"
            sub: "Auto-lock, screen off, suspend"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === idleRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: backupsRow
            surface: root
            captionOnFocus: true
            icon: "inbox"
            name: "Backups"
            sub: "Undo a settings change, restore originals"

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === backupsRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }

        SettingsRow {
            id: updatesRow
            surface: root
            captionOnFocus: true
            icon: "download"
            name: "Updates"
            sub: "Version and check for updates"
            last: true

            GlyphIcon {
                width: 16 * root.s
                height: 16 * root.s
                name: "chevron-right"
                color: root.focusRowItem === updatesRow ? Theme.cream : Theme.iconDim
                stroke: 2.2
            }
        }
    }
}
