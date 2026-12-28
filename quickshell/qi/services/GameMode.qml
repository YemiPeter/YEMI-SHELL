pragma Singleton
// From Quickintosh (GPL-3.0-or-later), services/GameMode.qml @ assembled-from-e73d11fadafc; see qi/NOTICE.

import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool enabled: false

    function toggle() {
        enabled = !enabled
    }

    function enable() {
        enabled = true
    }

    function disable() {
        enabled = false
    }

    Process {
        id: _onCmd
        command: [
            "hyprctl", "eval",
            "hl.config({" +
            " animations = { enabled = false }," +
            " decoration = {" +
            "   shadow = { enabled = false }," +
            "   blur = { enabled = false }," +
            "   rounding = 0," +
            " }," +
            " general = {" +
            "   gaps_in = 0," +
            "   gaps_out = 0," +
            "   border_size = 0," +
            "   allow_tearing = true," +
            " }," +
            "})"
        ]
        stderr: SplitParser {
            onRead: line => console.warn("GameMode enable error: " + line)
        }
    }
    Process {
        id: _onPowerCmd
        command: ["sh", "-c", "if systemctl -q is-active power-profiles-daemon; then f=${XDG_RUNTIME_DIR:-/tmp}/yemi-gamemode-power; [ -e $f ] || powerprofilesctl get > $f; powerprofilesctl set performance; fi"] // YEMI-Shell: the power mode before is kept
        stderr: SplitParser {
            onRead: line => console.warn("GameMode enable (power profile) error: " + line)
        }
    }

    Process {
        id: _offCmd
        command: ["hyprctl", "reload"]
        stderr: SplitParser {
            onRead: line => console.warn("GameMode disable error: " + line)
        }
    }
    Process {
        id: _offPowerCmd
        command: ["sh", "-c", "if systemctl -q is-active power-profiles-daemon; then f=${XDG_RUNTIME_DIR:-/tmp}/yemi-gamemode-power; p=$(cat $f 2>/dev/null); rm -f $f; powerprofilesctl set ${p:-balanced}; fi"]
        stderr: SplitParser {
            onRead: line => console.warn("GameMode disable (power profile) error: " + line)
        }
    }

    function _restore() {
        if (ShellConfig.ready) root.enabled = ShellConfig.options.session.gameMode
    }

    Component.onCompleted: root._restore()

    Connections {
        target: ShellConfig
        function onReadyChanged() { root._restore() }
    }

    onEnabledChanged: {
        if (ShellConfig.ready) ShellConfig.options.session.gameMode = enabled
        if (enabled) {
            _onCmd.running = true
            _onPowerCmd.running = true
        } else {
            _offCmd.running = true
            _offPowerCmd.running = true
        }
    }
}
