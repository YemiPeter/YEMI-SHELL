pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Io
import qs.compositor
import "Singletons"

/**
 * CONFIG BACKUPS sub-surface. Every settings screen that edits a Hyprland or
 * Niri file in place backs it up when it opens (Singletons/ConfigBackup.qml,
 * scripts/config-backup.sh). This screen undoes the last change to a file, or
 * puts back the first copy ever taken (the file as it was shipped). Undo is
 * itself undoable. After a restore the compositor reloads the file.
 */
SettingsSurface {
    id: root

    backSurface: "settings"
    implicitHeight: content.implicitHeight

    property string note: "A file is backed up when its settings screen opens."

    readonly property var choices: [{ label: "UNDO", value: "undo" }, { label: "ORIGINAL", value: "original" }]

    // The compositor-specific path for a row, "" when this setup does not have it.
    function pathFor(label) {
        var f = ConfigBackup.files;
        for (var i = 0; i < f.length; i++)
            if (f[i].label === label)
                return f[i].path;
        return "";
    }

    function labelFor(path) {
        var f = ConfigBackup.files;
        for (var i = 0; i < f.length; i++)
            if (f[i].path === path)
                return f[i].label;
        return path;
    }

    readonly property string lastLabel: {
        var order = ["Idle & lock", "Monitors", "Look", "Autostart", "Environment", "Input", "Keybinds"];
        for (var i = 0; i < order.length; i++)
            if (pathFor(order[i]) !== "")
                return order[i];
        return "";
    }

    function run(label, which) {
        var p = pathFor(label);
        if (p === "")
            return;
        if (which === "original")
            ConfigBackup.restoreOriginal(p);
        else
            ConfigBackup.undo(p);
    }

    Connections {
        target: ConfigBackup

        function onFinished(action, path, ok, message) {
            if (action === "backup")
                return;
            var name = root.labelFor(path);
            if (ok) {
                root.note = "Restored " + name + ".";
                reloadProc.command = path.indexOf("hypridle") >= 0
                    ? ["systemctl", "--user", "restart", "hypridle"]
                    : (Compositor.isHyprland ? ["setsid", "-f", "sh", "-c", "sleep 0.4; hyprctl reload"] : ["true"]);
                reloadProc.running = true;
            } else if (message.indexOf("no earlier version") >= 0) {
                root.note = "Nothing earlier to restore for " + name + ".";
            } else if (message.indexOf("no original copy") >= 0) {
                root.note = "No original copy of " + name + " yet. Open its settings screen once.";
            } else {
                root.note = "Could not restore " + name + ".";
            }
        }
    }

    Process {
        id: reloadProc
    }

    rows: [
            { item: kbRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Keybinds", v); } },
            { item: inRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Input", v); } },
            { item: envRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Environment", v); } },
            { item: autoRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Autostart", v); } },
            { item: lookRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Look", v); } },
            { item: monRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Monitors", v); } },
            { item: idleRow, kind: "seg", vals: ["undo", "original"], get: function () { return ""; }, set: function (v) { root.run("Idle & lock", v); } }
    ].filter(function (r) { return r.item.visible; })

    Column {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        spacing: 0

        SettingsHeader {
            s: root.s
            title: "BACKUPS"
            showBack: true
        }

        Item { width: 1; height: 12 * root.s }

        SettingsRow {
            id: kbRow
            surface: root
            name: "Keybinds"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Keybinds") !== ""
            last: root.lastLabel === "Keybinds"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Keybinds", v)
            }
        }

        SettingsRow {
            id: inRow
            surface: root
            name: "Input"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Input") !== ""
            last: root.lastLabel === "Input"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Input", v)
            }
        }

        SettingsRow {
            id: envRow
            surface: root
            name: "Environment"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Environment") !== ""
            last: root.lastLabel === "Environment"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Environment", v)
            }
        }

        SettingsRow {
            id: autoRow
            surface: root
            name: "Autostart"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Autostart") !== ""
            last: root.lastLabel === "Autostart"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Autostart", v)
            }
        }

        SettingsRow {
            id: lookRow
            surface: root
            name: "Look"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Look") !== ""
            last: root.lastLabel === "Look"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Look", v)
            }
        }

        SettingsRow {
            id: monRow
            surface: root
            name: "Monitors"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Monitors") !== ""
            last: root.lastLabel === "Monitors"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Monitors", v)
            }
        }

        SettingsRow {
            id: idleRow
            surface: root
            name: "Idle & lock"
            sub: "Undo last change, or restore the original"
            visible: root.pathFor("Idle & lock") !== ""
            last: root.lastLabel === "Idle & lock"

            SettingsSeg {
                s: root.s
                options: root.choices
                value: ""
                onPicked: (v) => root.run("Idle & lock", v)
            }
        }

        Text {
            topPadding: 12 * root.s
            leftPadding: 12 * root.s
            rightPadding: 12 * root.s
            width: parent.width
            text: root.note
            color: Theme.faint
            font.family: Theme.font
            font.pixelSize: 9.5 * root.s
            font.weight: Font.Medium
            wrapMode: Text.WordWrap
        }
    }
}
